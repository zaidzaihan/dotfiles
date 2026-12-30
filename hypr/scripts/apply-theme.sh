#!/bin/bash
# Recolour the whole desktop from a wallpaper (does NOT set the wallpaper itself).
# Used by: waypaper (post_command), Super+W / Super+Shift+W, Super+A.
#   apply-theme.sh /path/to/wallpaper.jpg
file="$1"
[ -f "$file" ] || { echo "usage: $0 <wallpaper>"; exit 1; }

echo "$file" > "$HOME/.cache/current_wallpaper"
wal -i "$file" -n -q
pywalfox update 2>/dev/null
hyprctl reload >/dev/null
pkill -USR1 kitty
eww reload >/dev/null 2>&1
# Thunar reads its colours at start: restart it, but never while one of its windows is open
if ! hyprctl clients -j | jq -e 'any(.[]; .class | test("^thunar$"; "i"))' >/dev/null; then
    thunar -q >/dev/null 2>&1; setsid -f thunar --daemon >/dev/null 2>&1
fi
~/.config/eww/scripts/power.sh wall >/dev/null 2>&1 &   # pre-build the power screen backdrop
