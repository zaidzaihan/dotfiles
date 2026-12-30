#!/bin/bash
# Super+V: clipboard history (cliphist) in the same rofi style as Wi-Fi/Bluetooth.
# Pick an entry to copy it again; first row clears the history.

# Pressing Super+V again closes the menu
pkill -x rofi && exit 0

if ! command -v cliphist >/dev/null; then
    notify-send -u critical -a Clipboard "cliphist isn't installed" "Run: sudo pacman -S cliphist"
    exit 1
fi

clear_row="󰃢	Clear clipboard history"
history=$(cliphist list)
[ -z "$history" ] && history=$'0\t(clipboard history is empty)'

n=$(( $(printf '%s\n' "$history" | wc -l) + 1 )); [ "$n" -gt 8 ] && n=8

choice=$(printf '%s\n%s\n' "$clear_row" "$history" |
    rofi -dmenu -i -p "Clipboard" \
         -display-columns 2 -display-column-separator $'\t' \
         -theme-str "listview { lines: $n; } window { width: 620px; }")

[ -z "$choice" ] && exit 0

if [ "$choice" = "$clear_row" ]; then
    cliphist wipe && notify-send -a Clipboard -t 1500 "Clipboard history cleared"
    exit 0
fi

printf '%s' "$choice" | cliphist decode | wl-copy
