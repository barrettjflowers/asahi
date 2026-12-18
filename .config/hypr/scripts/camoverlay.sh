#!/bin/bash
PIDFILE=/tmp/camoverlay-pid

if [ -f "$PIDFILE" ]; then
    kill "$(cat "$PIDFILE")" 2>/dev/null
    rm "$PIDFILE"
    exit 0
fi

# The camera only does 30 fps. Dropping every 5th frame gives 24 without the
# ~40 ms delay that --vf=fps=24 adds.
mpv --no-audio \
    --profile=low-latency \
    --untimed \
    --demuxer-lavf-o-append=video_size=1280x720 \
    --vf='lavfi=[select=mod(n\,5)]' \
    --no-border \
    --no-osc \
    --osd-level=0 \
    --ontop \
    --title="camera-overlay" \
    --geometry=620x349 \
    av://v4l2:/dev/v4l/by-path/platform-22a000000.isp-video-index0 &
echo $! > "$PIDFILE"
