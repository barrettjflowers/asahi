#!/usr/bin/env bash

# Usage: volume.sh up|down|toggle [mic]   (no second argument = speakers)

STEP=5
if [ "$2" = mic ]; then
    TARGET="@DEFAULT_AUDIO_SOURCE@"
    LABEL="Mic"
    LIMIT=(-l 1.5) # same as the 150% boost set in hyprland.lua and transcribe.sh
else
    TARGET="@DEFAULT_AUDIO_SINK@"
    LABEL="Volume"
    LIMIT=()
fi

get_volume() {
    wpctl get-volume "$TARGET" | sed -E 's/.* ([0-9.]+).*/\1/'
}

get_percent() {
    awk -v v="$(get_volume)" 'BEGIN{printf "%.0f", v*100}'
}

ID_FILE="/tmp/osd-notif-id"
osd_notify() {
    local old_id new_id
    old_id=$(cat "$ID_FILE" 2>/dev/null || echo 0)
    new_id=$(notify-send -r "$old_id" -p -t 1500 "$@")
    echo "$new_id" > "$ID_FILE"
}

case "$1" in
    up)
        wpctl set-volume "${LIMIT[@]}" "$TARGET" "${STEP}%+"
        ;;
    down)
        wpctl set-volume "$TARGET" "${STEP}%-"
        ;;
    toggle|mute)
        wpctl set-mute "$TARGET" toggle
        ;;
esac

if wpctl get-volume "$TARGET" | grep -q MUTED; then
    osd_notify "$LABEL" "Muted"
else
    osd_notify "$LABEL" "$(get_percent)%"
fi
