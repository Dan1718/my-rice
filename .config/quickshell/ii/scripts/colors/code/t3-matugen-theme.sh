#!/usr/bin/env bash
set -euo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/user/generated"
THEMES_DIR="${HOME}/.t3/userdata/themes"
PALETTE="$STATE_DIR/material_colors.scss"
THEME="$THEMES_DIR/matugen-rose.json"

[[ -r "$PALETTE" ]] || exit 0

scss_value() {
    local key="$1"
    awk -F': ' -v key="\$$key" '$1 == key { sub(/;$/, "", $2); print $2; exit }' "$PALETTE"
}

background="$(scss_value background)"
accent="$(scss_value primary)"
selection="$(scss_value primaryContainer)"
error="$(scss_value error)"
darkmode="$(scss_value darkmode)"

[[ "$background" =~ ^#[[:xdigit:]]{6}$ && "$accent" =~ ^#[[:xdigit:]]{6}$ ]] || exit 0
[[ "$selection" =~ ^#[[:xdigit:]]{6}$ ]] || selection="$accent"
[[ "$error" =~ ^#[[:xdigit:]]{6}$ ]] || error="$accent"

appearance=dark
[[ "$darkmode" == False ]] && appearance=light
mkdir -p "$THEMES_DIR"
tmp="$(mktemp "$THEMES_DIR/.matugen-rose.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
cat > "$tmp" <<JSON
{
  "name": "Matugen Rose",
  "appearance": "$appearance",
  "canvas": "$background",
  "accent": "$accent",
  "colors": {
    "terminalSelection": "$selection",
    "error": "$error"
  }
}
JSON
mv -f "$tmp" "$THEME"
trap - EXIT

# Reapply the published theme so connected clients receive each wallpaper update.
if command -v t3 >/dev/null 2>&1; then
    t3 theme set matugen-rose
elif [[ -x "$HOME/.t3/bin/t3" ]]; then
    "$HOME/.t3/bin/t3" theme set matugen-rose
fi
