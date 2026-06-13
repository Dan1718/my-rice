#!/usr/bin/env bash
# Cycle focus to next/prev window on the current workspace while preserving
# the fullscreen/maximize state: if the window we're leaving was
# fullscreen or maximized, the newly focused window takes over that state.
#
# NOTE: This config uses Hyprland's Lua config provider, so `hyprctl dispatch`
# expects Lua dispatch syntax (hl.dsp.*), not the legacy string syntax.
#
# Usage: cycle_keep_fullscreen.sh [next|prev]

dir="${1:-next}"

# Capture the fullscreen state of the window we're about to leave.
#   fullscreen        -> internal mode (0 none, 1 maximize, 2 fullscreen)
#   fullscreenClient  -> client mode
read -r internal client <<<"$(hyprctl activewindow -j | jq -r '"\(.fullscreen) \(.fullscreenClient)"')"

# Drop the leaving window's fullscreen state first so cyclenext can move
# focus (cyclenext is blocked while a window is fullscreen/maximized).
if [ "$internal" != "0" ] || [ "$client" != "0" ]; then
    hyprctl dispatch 'hl.dsp.window.fullscreen_state({ internal = 0, client = 0, action = "set" })' >/dev/null
fi

# Cycle focus (stays within current workspace by default).
if [ "$dir" = "prev" ]; then
    hyprctl dispatch 'hl.dsp.window.cycle_next({ next = false })' >/dev/null
else
    hyprctl dispatch 'hl.dsp.window.cycle_next()' >/dev/null
fi

# If the previous window had any fullscreen state, hand it to the new window.
if [ "$internal" != "0" ] || [ "$client" != "0" ]; then
    hyprctl dispatch "hl.dsp.window.fullscreen_state({ internal = $internal, client = $client, action = \"set\" })" >/dev/null
fi
