#!/bin/bash
# Super+A: fetch a random safe-for-work wallpaper from wallhaven.cc and apply it as the theme.
# Only the current download is kept in ~/Pictures/Wallpaper/fetched (Super+Ctrl+A saves one).

DIR="$HOME/Pictures/Wallpaper/fetched"
mkdir -p "$DIR"

# Safe-for-work only, three layers:
#   1. purity=100   -> wallhaven only returns images rated SFW
#   2. EXCLUDE tags -> drop borderline tags that can still be rated SFW
#   3. purity check -> each result's own rating is re-checked before download
API="https://wallhaven.cc/api/v1/search"
EXCLUDE="-ecchi -swimwear -bikini -lingerie -underwear -cleavage -panties -bathing"

# stays on screen until this script ends (mako: [category=progress])
nid=$(notify-send -a Wallpaper -c progress -p "Fetching a random wallpaper...")
trap '[ -n "$nid" ] && makoctl dismiss -n "$nid" 2>/dev/null' EXIT

# categories=111 -> general + anime + people (everything)
url=$(curl -sfG --max-time 15 "$API" \
        --data-urlencode "q=$EXCLUDE" \
        -d categories=111 -d purity=100 \
        -d atleast=1920x1080 -d ratios=16x9 -d sorting=random | python3 -c '
import json, sys, random
d = [x for x in json.load(sys.stdin)["data"]
     if x.get("purity") == "sfw" and x["file_size"] < 8_000_000]
print(random.choice(d)["path"] if d else "")
')

if [ -z "$url" ]; then
    notify-send -u critical -a Wallpaper "Couldn't fetch a wallpaper" "Check your internet connection."
    exit 1
fi

file="$DIR/$(basename "$url")"
if ! curl -sf --max-time 60 -o "$file" "$url"; then
    rm -f "$file"
    notify-send -u critical -a Wallpaper "Download failed" "$url"
    exit 1
fi
echo "$file" > "$HOME/.cache/current_wallpaper"

# Keep only the current download
find "$DIR" -maxdepth 1 -type f ! -path "$file" -delete

# Apply: same pipeline as the Super+W theme switcher
awww img "$file" --transition-type grow --transition-fps 120 --transition-pos 0.5,0.5 --transition-duration 1.2
~/.config/hypr/scripts/apply-theme.sh "$file"

thumb=$(~/.config/hypr/scripts/notify-thumb.sh "$file"); notify-send -a Wallpaper -i "$thumb" "New wallpaper" "$(basename "$file")"
