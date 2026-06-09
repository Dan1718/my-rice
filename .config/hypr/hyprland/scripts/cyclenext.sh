#!/usr/bin/env bash
# cyclenext.sh — cycle windows while preserving fullscreen state
# Usage: cyclenext.sh [prev]

DIRECTION="${1:-}"

# Get fullscreen state of current window before switching
FULLSCREEN=$(hyprctl activewindow -j | python3 -c "
import sys, json
d = json.load(sys.stdin)
fs = d.get('fullscreen', 0)
fsc = d.get('fullscreenClient', 0)
print(fs, fsc)
" 2>/dev/null)

FS_STATE=$(echo "$FULLSCREEN" | awk '{print $1}')
FSC_STATE=$(echo "$FULLSCREEN" | awk '{print $2}')

# Cycle to the next/prev window
if [ "$DIRECTION" = "prev" ]; then
    hyprctl dispatch cyclenext prev
else
    hyprctl dispatch cyclenext
fi

# Re-apply fullscreen if the previous window was fullscreen
if [ "$FS_STATE" = "1" ]; then
    # fullscreen=0 is real fullscreen, fullscreen=1 is maximize
    if [ "$FSC_STATE" = "0" ]; then
        hyprctl dispatch fullscreen 0
    else
        hyprctl dispatch fullscreen 1
    fi
fi
