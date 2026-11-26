#!/usr/bin/env bash

set -u

if ! hyprctl monitors -j | jq -e 'any(.[]; .name == "HDMI-A-1")' >/dev/null; then
    exit 0
fi

for workspace in 1 2 3 4 5 6; do
    hyprctl dispatch "hl.dsp.workspace.move({ workspace = \"$workspace\", monitor = \"HDMI-A-1\" })" >/dev/null
done

for workspace in 7 8 9 10; do
    hyprctl dispatch "hl.dsp.workspace.move({ workspace = \"$workspace\", monitor = \"eDP-1\" })" >/dev/null
done
