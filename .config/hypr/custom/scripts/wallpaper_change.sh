#!/usr/bin/env bash
set -euo pipefail

WALLPAPER_DIR="${WALLPAPER_DIR:-$HOME/Pictures/Wallpapers}"
SWITCHWALL="${SWITCHWALL:-$HOME/.config/quickshell/ii/scripts/colors/switchwall.sh}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hypr"
STATE_FILE="$STATE_DIR/custom-wallpaper-index"

export ILLOGICAL_IMPULSE_VIRTUAL_ENV="${ILLOGICAL_IMPULSE_VIRTUAL_ENV:-$HOME/.local/state/quickshell/.venv}"

usage() {
  printf 'Usage: %s [1-12|next|prev|random]\n' "${0##*/}"
}

resolve_index() {
  case "${1:-next}" in
    next)
      local current=0
      [[ -f "$STATE_FILE" ]] && current="$(<"$STATE_FILE")"
      [[ "$current" =~ ^[0-9]+$ ]] || current=0
      printf '%s\n' $((current % 12 + 1))
      ;;
    prev)
      local current=1
      [[ -f "$STATE_FILE" ]] && current="$(<"$STATE_FILE")"
      [[ "$current" =~ ^[0-9]+$ ]] || current=1
      printf '%s\n' $(((current + 10) % 12 + 1))
      ;;
    random)
      shuf -i 1-12 -n 1
      ;;
    [1-9]|1[0-2])
      printf '%s\n' "$1"
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
}

index="$(resolve_index "${1:-next}")"
wallpaper="$WALLPAPER_DIR/$index.jpg"

if [[ ! -f "$wallpaper" ]]; then
  notify-send -a 'Wallpaper switcher' 'Wallpaper not found' "$wallpaper" 2>/dev/null || true
  printf 'Wallpaper not found: %s\n' "$wallpaper" >&2
  exit 1
fi

if [[ ! -x "$SWITCHWALL" ]]; then
  notify-send -a 'Wallpaper switcher' 'switchwall.sh is not executable' "$SWITCHWALL" 2>/dev/null || true
  printf 'switchwall.sh is not executable: %s\n' "$SWITCHWALL" >&2
  exit 1
fi

mkdir -p "$STATE_DIR"
printf '%s\n' "$index" > "$STATE_FILE"

"$SWITCHWALL" "$wallpaper"
