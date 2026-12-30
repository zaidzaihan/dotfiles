#!/bin/bash
# Called by waypaper after you pick a wallpaper:
# close the picker, then recolour everything to match.
read -d '' fixed <<< "$1"
hyprctl dispatch 'hl.dsp.window.close({ window = "class:waypaper" })' >/dev/null
exec "$HOME/.config/hypr/scripts/apply-theme.sh" "${fixed%$'\n'}"
