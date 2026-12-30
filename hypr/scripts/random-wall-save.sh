#!/bin/bash
# Super+Ctrl+A: keep the current fetched wallpaper permanently (joins the Super+W rotation).
# Always answers with a notification: saved, already saved, nothing to save, or failed.
keep="$HOME/Pictures/Wallpaper"
f=$(cat "$HOME/.cache/current_wallpaper" 2>/dev/null)
say() { notify-send -a Wallpaper "$@"; }

case "$f" in
    "$keep/fetched/"*) ;;
    "$keep/"*) say "Already in your favourites" "$(basename "$f")"; exit ;;
    *) say "Nothing to save" "The current wallpaper isn't a fetched one."; exit ;;
esac

dest="$keep/$(basename "$f")"
if cmp -s "$f" "$dest"; then
    title="Already in your favourites"
elif [ ! -e "$dest" ] && cp "$f" "$dest" && cmp -s "$f" "$dest"; then
    title="Saved to favourites"
else
    say -u critical "Couldn't save the wallpaper" "$(basename "$f")"; exit 1
fi
thumb=$(~/.config/hypr/scripts/notify-thumb.sh "$f")
say -i "$thumb" "$title" "Super + W to find it again"
