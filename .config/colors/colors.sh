#!/bin/bash
# One source of truth — edit the 5 hex values below, then run ./colors.sh

BACKGROUND="1d262f"
TEXT="a1aab5"
ACCENT="a1aab5"
INACTIVE="27323f"
URGENT="004a9e"

# Text in the middle of the wallpaper; \n starts a new line, empty = solid color
QUOTE="i have no knowledge, thus i must larp"

DIR="$(cd "$(dirname "$0")" && pwd)"

# Vivaldi UI theme: `colors.sh --vivaldi` writes the palette into the user theme
# named VIVALDI_THEME and selects it. Vivaldi overwrites Preferences while it runs, so this waits
# for it to close. Run in the background below and before Vivaldi in hyprland.lua.
VIVALDI_THEME="system 2"
VIVALDI_DIR="${VIVALDI_DIR:-$HOME/.config/vivaldi-snapshot}"

vivaldi_running() {
    local lock
    lock=$(readlink "$VIVALDI_DIR/SingletonLock") || return 1
    [[ $(cat "/proc/${lock##*-}/comm" 2>/dev/null) == vivaldi-bin ]]
}

if [[ $1 == --vivaldi ]]; then
    while vivaldi_running; do sleep 0.5; done
    python3 - "$VIVALDI_DIR/Default/Preferences" "$VIVALDI_THEME" "#$BACKGROUND" "#$TEXT" "#$ACCENT" << 'PYEOF'
import json, os, sys
path, name, bg, fg, accent = sys.argv[1:]
with open(path, encoding="utf-8") as f:
    prefs = json.load(f)
themes = [t for t in prefs["vivaldi"]["themes"]["user"] if t["name"] == name]
if not themes:
    sys.exit(f"Vivaldi: no user theme named {name!r}")
colors = {"colorBg": bg, "colorFg": fg, "colorHighlightBg": accent, "colorAccentBg": accent}
before = json.dumps(prefs)
for t in themes:
    t.update(colors)
# Select the theme too: in the light/dark slot in use, or directly with scheduling off
viv = prefs["vivaldi"]
schedule = viv.setdefault("theme", {}).setdefault("schedule", {})
mode = schedule.get("enabled", 1)  # 0 off, 1 follow the OS (default), 2 timeline
if mode == 0:
    viv["themes"]["current"] = themes[0]["id"]
elif mode == 1:
    slot = "dark" if viv.get("system", {}).get("desktop_theme_color") == 1 else "light"
    schedule.setdefault("o_s", {"light": "Vivaldi1", "dark": "Vivaldi2"})[slot] = themes[0]["id"]
if json.dumps(prefs) == before:
    sys.exit()
tmp = path + ".colors-tmp"
with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
    json.dump(prefs, f, ensure_ascii=False, separators=(",", ":"))
os.replace(tmp, path)
PYEOF
    exit
fi

BG_R=$((16#${BACKGROUND:0:2}))
BG_G=$((16#${BACKGROUND:2:2}))
BG_B=$((16#${BACKGROUND:4:2}))

TEXT_R=$((16#${TEXT:0:2}))
TEXT_G=$((16#${TEXT:2:2}))
TEXT_B=$((16#${TEXT:4:2}))

INACTIVE_R=$((16#${INACTIVE:0:2}))
INACTIVE_G=$((16#${INACTIVE:2:2}))
INACTIVE_B=$((16#${INACTIVE:4:2}))

BR_INACTIVE="$INACTIVE_R, $INACTIVE_G, $INACTIVE_B"

# SURFACE: BACKGROUND moved 10% away from itself (Waybar module backgrounds):
# toward white on a dark BACKGROUND, toward black on a light one
if (( (BG_R * 299 + BG_G * 587 + BG_B * 114) / 1000 > 127 )); then
    SURFACE_R=$(( BG_R - BG_R / 10 ))
    SURFACE_G=$(( BG_G - BG_G / 10 ))
    SURFACE_B=$(( BG_B - BG_B / 10 ))
    SURFACE2_R=$(( BG_R - BG_R * 15 / 100 ))
    SURFACE2_G=$(( BG_G - BG_G * 15 / 100 ))
    SURFACE2_B=$(( BG_B - BG_B * 15 / 100 ))
    CLAUDE_BASE="light-ansi"
else
    SURFACE_R=$(( BG_R + (255 - BG_R) / 10 ))
    SURFACE_G=$(( BG_G + (255 - BG_G) / 10 ))
    SURFACE_B=$(( BG_B + (255 - BG_B) / 10 ))
    SURFACE2_R=$(( BG_R + (255 - BG_R) * 15 / 100 ))
    SURFACE2_G=$(( BG_G + (255 - BG_G) * 15 / 100 ))
    SURFACE2_B=$(( BG_B + (255 - BG_B) * 15 / 100 ))
    CLAUDE_BASE="dark-ansi"
fi
SURFACE=$(printf '%02x%02x%02x' $SURFACE_R $SURFACE_G $SURFACE_B)
# SURFACE2: the same, 15% (Claude Code hover/selection, one step past SURFACE)
SURFACE2=$(printf '%02x%02x%02x' $SURFACE2_R $SURFACE2_G $SURFACE2_B)

cat > "$DIR/colors.css" << EOF
@define-color background rgba($BG_R, $BG_G, $BG_B, 1.0);
@define-color text #$TEXT;
@define-color accent #$ACCENT;
@define-color inactive #$INACTIVE;
@define-color urgent #$URGENT;
@define-color surface #$SURFACE;
EOF

cat > "$DIR/colors.rasi" << EOF
* {
    bg:                          #$BACKGROUND;
    foreground-color:            #$TEXT;
    foreground-color-alt:        #$ACCENT;
    accent-color:                #$ACCENT;
    border-color:                #$ACCENT;
    on:                          #$ACCENT;
    off:                         #$INACTIVE;
    urgent:                      #$URGENT;
    surface:                     #$SURFACE;
}
EOF

cat > "$DIR/hyprland-colors.conf" << EOF
# Auto-generated from colors.sh
\$background = rgba(${BACKGROUND}ee)
\$text = rgb($TEXT)
\$accent = rgb($ACCENT)
\$inactive = rgb($INACTIVE)
\$urgent = rgb($URGENT)
EOF

cat > "$DIR/hyprland-colors.lua" << EOF
-- Auto-generated from colors.sh
return {
    background = "rgba(${BACKGROUND}ee)",
    text = "rgb($TEXT)",
    accent = "rgb($ACCENT)",
    inactive = "rgb($INACTIVE)",
    urgent = "rgb($URGENT)",
    surface2 = "rgb($SURFACE2)",
}
EOF

# tmux: @vars and status/message/copy-mode styles for ~/.tmux.conf
cat > "$DIR/tmux-colors.conf" << EOF
# Auto-generated from colors.sh
set -g @background "#$BACKGROUND"
set -g @text "#$TEXT"
set -g @accent "#$ACCENT"
set -g @inactive "#$INACTIVE"
set -g @urgent "#$URGENT"
set -g @surface "#$SURFACE"
set -g status-style "fg=#$TEXT,bg=default"
set -g message-style "fg=#$TEXT,bg=#$SURFACE,bold"
set -g message-command-style "fg=#$TEXT,bg=#$SURFACE,bold"
set -g mode-style "fg=#$TEXT,bg=#$SURFACE"
set -g copy-mode-match-style "fg=#$TEXT,bg=#$INACTIVE"
set -g copy-mode-current-match-style "fg=#$BACKGROUND,bg=#$ACCENT,bold"
set -g copy-mode-mark-style "fg=#$BACKGROUND,bg=#$URGENT"
EOF

# Waybar calendar tooltip: Pango markup can't read @define-color, so write SURFACE in directly
sed -i -E "s|(\"today\": \"<span background='#)[0-9a-fA-F]{6}|\\1$SURFACE|" ~/.config/waybar/config

mkdir -p ~/.config/swaync
cat > ~/.config/swaync/style.css << CSSEOF
/* swaync style — generated by colors.sh */

* {
  font-family: "JetBrainsMono Nerd Font Mono", monospace;
  font-size: 13px;
  font-weight: 700;
}

.notification-row {
  outline: none;
  margin: 8px 10px;
}

/* push popups below the Waybar */
.floating-notifications {
  padding-top: 7px;
}

.notification-row:focus,
.notification-row:hover {
  background: transparent;
  border-radius: 10px;
}

.notification {
  border-radius: 10px;
  border: none;
  background: #$SURFACE;
  padding: 0;
  margin: 0;
}

.notification-content {
  background: transparent;
  padding: 12px;
}

.notification-default-action {
  padding: 8px 12px;
  border-radius: 8px;
  background: transparent;
  color: #$TEXT;
  border: 1px solid transparent;
}

.notification-action {
  padding: 8px 12px;
  border-radius: 8px;
  background: #$INACTIVE;
  color: #$TEXT;
  border: 1px solid transparent;
}

.notification-default-action:hover,
.notification-action:hover {
  background: #$INACTIVE;
}

.notification-action:not(:last-child) {
  border-radius: 8px;
}

.notification-action:disabled {
  opacity: 0.5;
}

.close-button {
  background: #$URGENT;
  color: #$BACKGROUND;
  border-radius: 50%;
  padding: 2px;
}

.image {
  border-radius: 8px;
}

.summary {
  font-weight: 700;
  color: #$TEXT;
}

.body {
  color: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.9);
}

.time {
  color: rgba($TEXT_R, $TEXT_G, $TEXT_B, 0.6);
}

.notification.critical {
  border: 2px solid #$URGENT;
}

.notification.critical .notification-default-action {
  border-top: 3px solid #$URGENT;
}

.control-center {
  border-radius: 10px;
  border: 2px solid #$ACCENT;
  background: rgba($BG_R, $BG_G, $BG_B, 0.92);
  padding: 8px;
}

.control-center-list {
  background: transparent;
}

.control-center-list-placeholder {
  color: #$TEXT;
  opacity: 0.6;
}

.control-center-clear-all {
  color: #$TEXT;
  background: rgba($BR_INACTIVE, 0.6);
}

.control-center-clear-all:hover {
  background: #$INACTIVE;
  color: #$ACCENT;
}

.floating-bar {
  background: rgba($BG_R, $BG_G, $BG_B, 0.9);
  color: #$TEXT;
  border-radius: 10px;
  border: 1px solid #$INACTIVE;
}
CSSEOF

cat > ~/.config/swaync/config.json << JSONEOF
{
  "\$schema": "/etc/xdg/swaync/configSchema.json",
  "ignore-gtk-theme": true,
  "positionX": "right",
  "positionY": "top",
  "layer": "overlay",
  "layer-shell": true,
  "layer-shell-cover-screen": true,
  "cssPriority": "user",
  "notification-2fa-action": true,
  "notification-inline-replies": false,
  "notification-body-image-height": 100,
  "notification-body-image-width": 200,
  "timeout": 10,
  "timeout-low": 5,
  "timeout-critical": 0,
  "fit-to-screen": true,
  "relative-timestamps": true,
  "notification-window-width": 290,
  "keyboard-shortcuts": true,
  "notification-grouping": true,
  "image-visibility": "when-available",
  "transition-time": 0,
  "hide-on-clear": true,
  "hide-on-action": true,
  "text-empty": "No Notifications",
  "script-fail-notify": true,
  "widgets": []
}
JSONEOF

# Inside Neovim's :terminal (no COLORTERM) Claude Code has only 256 colors and
# turns each theme color into the nearest xterm-256 index (chalk's rgbToAnsi256):
# the border shows light gray, past prompts yellow. Point those indexes in kitty at
# the real colors. When two colors land on one index, the later one takes the next
# free index and the theme names that index itself, as ansi256(n).
idx256() {  # hex -> xterm-256 index, as chalk computes it
    local r=$((16#${1:0:2})) g=$((16#${1:2:2})) b=$((16#${1:4:2}))
    if (( r == g && g == b )); then
        if (( r < 8 )); then echo 16
        elif (( r > 248 )); then echo 231
        else echo $(( ((r - 8) * 48 + 247) / 494 + 232 )); fi
    else
        echo $(( 16 + 36 * ((r * 10 + 255) / 510) + 6 * ((g * 10 + 255) / 510) + (b * 10 + 255) / 510 ))
    fi
}
KITTY_256=""
declare -A CLAUDE_COLOR USED_256
for name in SURFACE SURFACE2 BACKGROUND; do
    hex=${!name}
    idx=$(idx256 $hex)
    CLAUDE_COLOR[$name]="#$hex"
    while [[ -n ${USED_256[$idx]} ]]; do
        idx=$(( idx < 255 ? idx + 1 : 16 ))
        CLAUDE_COLOR[$name]="ansi256($idx)"
    done
    USED_256[$idx]=1
    KITTY_256+="color$idx #$hex"$'\n'
done

# Claude Code theme (selected in ~/.claude/settings.json as "custom:ansi-bright"):
# past prompts on SURFACE, hover/mouse selection on SURFACE2, prompt border hidden
mkdir -p ~/.claude/themes
cat > ~/.claude/themes/ansi-bright.json << JSONEOF
{
  "name": "ansi-bright",
  "base": "$CLAUDE_BASE",
  "overrides": {
    "userMessageBackground": "${CLAUDE_COLOR[SURFACE]}",
    "userMessageBackgroundHover": "${CLAUDE_COLOR[SURFACE2]}",
    "selectionBg": "${CLAUDE_COLOR[SURFACE2]}",
    "promptBorder": "${CLAUDE_COLOR[BACKGROUND]}"
  }
}
JSONEOF
awk -v block="$KITTY_256" '
    /^# END_CLAUDE_256$/ { printf "%s", block; skip = 0 }
    !skip { print }
    /^# BEGIN_CLAUDE_256$/ { skip = 1 }
' ~/.config/kitty/kitty.conf > ~/.config/kitty/kitty.conf.tmp && mv ~/.config/kitty/kitty.conf.tmp ~/.config/kitty/kitty.conf
kill -USR1 $(pgrep -x kitty) 2>/dev/null

# Vivaldi new tab page (about:blank can't be themed): solid BACKGROUND page
cat > ~/.config/css/newtab.html << HTMLEOF
<!doctype html><meta charset="utf-8"><title>New Tab</title><style>html,body{margin:0;height:100%;background:#$BACKGROUND}</style>
HTMLEOF

# Wallpaper (hyprpaper.conf): QUOTE in TEXT on BACKGROUND, at the panel's native size
WALLPAPER=~/Pictures/wallpapers/quote.png
magick -size 2560x1664 "xc:#$BACKGROUND" \
    -font "$(fc-match -f '%{file}' 'JetBrainsMono NFM SemiBold')" -pointsize 44 -fill "#$TEXT" \
    -gravity center -annotate +0+0 "${QUOTE//%/%%}" "$WALLPAPER"
hyprctl hyprpaper wallpaper ",$WALLPAPER,cover" > /dev/null

# Vivaldi UI theme: replace any older waiter, then write once Vivaldi is closed
pkill -f 'colors\.sh --vivaldi$'
setsid -f bash "$DIR/colors.sh" --vivaldi > /dev/null 2>&1
vivaldi_running && echo "Vivaldi is open: its theme updates when you close it and start it again"

echo "Wrote colors.css, colors.rasi, Hyprland colors, tmux-colors.conf, swaync/style.css, swaync/config.json, css/newtab.html, ~/.claude/themes/ansi-bright.json, kitty.conf Claude 256-color block, wallpapers/quote.png"
