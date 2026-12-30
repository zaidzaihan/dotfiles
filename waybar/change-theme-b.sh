#!/bin/bash

# Directory containing wallpapers
WALLPAPER_DIR="$HOME/Pictures/Wallpaper"
STATE_FILE="$HOME/.current_wallpaper_index"

mapfile -t WALLPAPERS < <(find "$WALLPAPER_DIR" -type f \( -iname '*.jpg' -o -iname '*.png' \) | sort)

# Get number of wallpapers
NUM_WALLPAPERS=${#WALLPAPERS[@]}
if [ "$NUM_WALLPAPERS" -eq 0 ]; then
    echo "No wallpapers found in $WALLPAPER_DIR"
    exit 1
fi

if [ -f "$STATE_FILE" ]; then
    INDEX=$(<"$STATE_FILE")
    INDEX=$(( (INDEX - 1 + NUM_WALLPAPERS) % NUM_WALLPAPERS ))
else
    INDEX=$((NUM_WALLPAPERS - 1))
fi

echo "$INDEX" > "$STATE_FILE"

CURRENT_WALLPAPER="${WALLPAPERS[$INDEX]}"

thumb=$(~/.config/hypr/scripts/notify-thumb.sh "$CURRENT_WALLPAPER"); notify-send -i "$thumb" "Theme reversed" "Previous wallpaper applied."
awww img "$CURRENT_WALLPAPER" --transition-type grow --transition-fps 120 --transition-pos 40,2120
~/.config/hypr/scripts/apply-theme.sh "$CURRENT_WALLPAPER"
