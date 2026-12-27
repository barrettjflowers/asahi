#!/bin/bash
# No args: toggle speaking the clipboard (Super+Shift+T).
# "-": speak stdin silently, replacing anything already playing (Claude Code speak plugin).
# Playback runs as the transient user unit voice-agent, so it outlives whatever started it.
UNIT=voice-agent
# Main engine: Qwen3-TTS 0.6B on the GPU (qwentts.cpp), models and cloned voices in
# ~/.local/share/qwen-tts. Its server is the user unit qwen-tts: started on first use,
# stopped after QWEN_IDLE without speech.
# Fallback: Kokoro-82M on the CPU (kokoro-onnx), in ~/.local/share/kokoro (venv + models),
# used when Qwen fails, while gemma is running, or with VOICE_AGENT_ENGINE=kokoro.
ENGINE="${VOICE_AGENT_ENGINE:-qwen}"
QWEN_VOICE="${VOICE_AGENT_QWEN_VOICE:-duet}"
QWEN_IDLE=2min
# Kokoro voice or a weighted blend, e.g. "bf_emma" or "bf_emma:0.6,af_heart:0.4".
VOICE="${VOICE_AGENT_VOICE:-bf_emma:0.6,af_heart:0.4}"
SPEED="${VOICE_AGENT_SPEED:-1.0}"
LANG_CODE="${VOICE_AGENT_LANG:-en-gb}"
KOKORO=/home/barrettjflowers/.local/share/kokoro
PY="$KOKORO/venv/bin/python"
[ -x "$PY" ] || { notify-send "Voice agent" "Kokoro venv not found"; exit 1; }
MPV=$(command -v mpv) || { notify-send "Voice agent" "mpv not found"; exit 1; }

STDIN=0
[ "$1" = "-" ] && STDIN=1

if systemctl --user is-active --quiet "$UNIT"; then
    systemctl --user stop "$UNIT"
    if [ "$STDIN" = 0 ]; then
        notify-send "Voice agent" "Stopped"
        exit 0
    fi
fi

if [ "$STDIN" = 1 ]; then
    text=$(cat)
    [ -z "$text" ] && exit 0
else
    text=$(wl-paste 2>/dev/null)
    [ -z "$text" ] && { notify-send "Voice agent" "Clipboard empty"; exit 0; }
fi

text="${text#"${text%%[![:space:]]*}"}"
text="${text%"${text##*[![:space:]]}"}"

file=$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/voice-agent.XXXXXX")
printf '%s' "$text" > "$file"

# A worker thread synthesizes ahead while mpv plays raw 24 kHz s16 PCM.
read -r -d '' PLAYER <<'PY'
import base64, json, os, queue, re, subprocess, sys, threading, time, urllib.request

engine, qwen_voice, voice, speed, lang, models, path, mpv = sys.argv[1:9]
with open(path) as f:
    text = f.read()
os.unlink(path)

HOME = os.path.expanduser("~")
QWEN = f"{HOME}/.local/share/qwen-tts"
SERVER = f"{HOME}/.local/src/qwentts.cpp/build/tts-server"
PORT = "9932"
URL = f"http://127.0.0.1:{PORT}"
SECOND = 48000  # bytes of audio per second


def split(limit, first):
    chunks, cur = [], ""
    for part in re.split(r"(?<=[.!?;:])\s+|\n+", text):
        part = part.strip()
        if not part:
            continue
        if cur and len(cur) + len(part) > (limit if chunks else first):
            chunks.append(cur)
            cur = part
        else:
            cur = f"{cur} {part}".strip()
    if cur:
        chunks.append(cur)
    return chunks


def unit_active(name):
    return subprocess.run(["systemctl", "--user", "is-active", "--quiet", name]).returncode == 0


def post(route, body, timeout):
    return urllib.request.urlopen(urllib.request.Request(
        URL + route, json.dumps(body).encode(), {"Content-Type": "application/json"}), timeout=timeout)


def healthy():
    try:
        with urllib.request.urlopen(f"{URL}/health", timeout=1) as r:
            return r.status == 200
    except OSError:
        return False


def qwen_start():
    if not unit_active("qwen-tts"):
        # The GGML_VK_* values split the GPU work into small jobs so the desktop stays
        # smooth; SERIAL_CONV_NODES needs desktop-friendly.patch (in ~/.local/share/qwen-tts).
        subprocess.run(
            ["systemd-run", "--user", "--quiet", "--collect", "--unit=qwen-tts",
             "-p", "MemoryMax=4G", "-p", "MemorySwapMax=0", "-p", "OOMScoreAdjust=1000",
             "-E", "GGML_VK_MAX_NODES_PER_SUBMIT=10", "-E", "GGML_VK_SERIAL_CONV_NODES=100",
             SERVER, "--model", f"{QWEN}/models/qwen-talker-0.6b-base-Q4_K_M.gguf",
             "--codec", f"{QWEN}/models/qwen-tokenizer-12hz-Q8_0.gguf",
             "--host", "127.0.0.1", "--port", PORT],
            check=True, stderr=subprocess.PIPE)
    deadline = time.monotonic() + 15
    while not healthy():
        if time.monotonic() > deadline or not unit_active("qwen-tts"):
            raise RuntimeError("server did not start")
        time.sleep(0.1)
    # Registered voices live in the server's memory, so send it every time.
    ref = f"{QWEN}/voices/{qwen_voice}"
    b64 = lambda ext: base64.b64encode(open(f"{ref}.{ext}", "rb").read()).decode()
    post("/v1/audio/voices", {"name": qwen_voice, "ref_text": open(f"{ref}.txt").read(),
                              "spk_b64": b64("spk"), "rvq_b64": b64("rvq")}, 15).read()


def qwen_speak(chunk):
    # max_new_tokens (12.5 per second of audio) stops a run that never ends by itself.
    with post("/v1/audio/speech",
              {"input": chunk, "voice": qwen_voice, "language": "English", "response_format": "pcm",
               "seed": 42, "max_new_tokens": 80 + 2 * len(chunk)}, 30) as r:
        while data := r.read1(65536):
            yield data


def kokoro_speak(chunks):
    import numpy as np
    from kokoro_onnx import Kokoro
    kokoro = Kokoro(f"{models}/kokoro-v1.0.onnx", f"{models}/voices-v1.0.bin")
    style = voice
    if ":" in voice:
        style = 0
        for part in voice.split(","):
            name, weight = part.split(":")
            style = style + kokoro.get_voice_style(name.strip()) * float(weight)
    for c in chunks:
        try:
            samples, _ = kokoro.create(c, voice=style, speed=float(speed), lang=lang)
            yield (np.clip(samples, -1, 1) * 32767).astype("<i2").tobytes()
        except Exception as e:
            print(f"kokoro: {e}", file=sys.stderr)


def synthesize():
    use_qwen = engine == "qwen"
    if use_qwen and unit_active("gemma.scope"):
        print("gemma is running, using Kokoro", file=sys.stderr)
        use_qwen = False
    rest = split(300, 80)  # Kokoro returns whole chunks: a short first one starts sooner
    if use_qwen:
        rest = split(300, 300)
        try:
            qwen_start()
            while rest:
                spoken = False
                try:
                    for data in qwen_speak(rest[0]):
                        spoken = True
                        yield data
                    if not spoken:
                        raise RuntimeError("no audio returned")
                finally:
                    if spoken:
                        rest.pop(0)  # never repeat a chunk that was partly heard
        except Exception as e:
            print(f"qwen: {e}", file=sys.stderr)
            subprocess.run(["notify-send", "Voice agent", f"Qwen failed, using Kokoro: {e}"])
    if rest:
        yield from kokoro_speak(rest)


q = queue.Queue()


def worker():
    try:
        for data in synthesize():
            q.put(data)
    finally:
        q.put(None)


threading.Thread(target=worker, daemon=True).start()

# Hold back the first second: Qwen generates only slightly faster than it plays.
head, more = b"", True
while more and len(head) < SECOND:
    data = q.get()
    more = data is not None
    head += data or b""
if not head:
    sys.exit(0)
player = subprocess.Popen(
    [mpv, "--no-video", "--really-quiet", "--force-media-title=Voice agent",
     "--demuxer=rawaudio", "--demuxer-rawaudio-format=s16le",
     "--demuxer-rawaudio-rate=24000", "--demuxer-rawaudio-channels=1", "-"],
    stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
player.stdin.write(head)
player.stdin.flush()
while more and (data := q.get()) is not None:
    player.stdin.write(data)
    player.stdin.flush()
player.stdin.close()
player.wait()
PY

[ "$STDIN" = 0 ] && notify-send "Voice agent" "Speaking clipboard..."
# The idle timer is off while speaking and starts again when this unit ends or is stopped.
# Stopping the unit first waits out one that is just ending, which would restart the timer.
systemctl --user stop "$UNIT" qwen-tts-idle.timer 2>/dev/null
systemd-run --user --quiet --collect --unit="$UNIT" --description="Voice agent playback" \
    -p ExecStopPost="systemd-run --user --quiet --collect --unit=qwen-tts-idle --on-active=$QWEN_IDLE --timer-property=AccuracySec=10s systemctl --user stop qwen-tts.service" \
    "$PY" -P -c "$PLAYER" "$ENGINE" "$QWEN_VOICE" "$VOICE" "$SPEED" "$LANG_CODE" "$KOKORO/models" "$file" "$MPV"
