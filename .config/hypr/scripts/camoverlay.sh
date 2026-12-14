#!/bin/bash
PIDFILE=/tmp/camoverlay-pid

if [ -f "$PIDFILE" ]; then
    kill "$(cat "$PIDFILE")" 2>/dev/null
    rm "$PIDFILE"
    exit 0
fi

mpv --no-audio \
    --profile=low-latency \
    --no-border \
    --no-osc \
    --osd-level=0 \
    --ontop \
    --title="camera-overlay" \
    --geometry=620x349 \
    av://v4l2:/dev/v4l/by-path/platform-22a000000.isp-video-index0 &
echo $! > "$PIDFILE"
