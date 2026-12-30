#!/bin/bash
# Wi-Fi picker: rofi menu on top of nmcli (NetworkManager)

# Size the menu to its items (max 8) so short menus don't leave empty space
rofi_menu() {
    local items n
    items=$(cat)
    n=$(printf '%s\n' "$items" | wc -l); [ "$n" -gt 8 ] && n=8
    printf '%s\n' "$items" | rofi -dmenu -i -p "$1" -theme-str "listview { lines: $n; }" "${@:2}"
}

# Clicking the icon again closes the menu
pkill -x rofi && exit 0

if [ "$(nmcli -t radio wifi)" = "disabled" ]; then
    choice=$(printf '󰖩  Turn Wi-Fi on\n' | rofi_menu "Wi-Fi")
    [ -n "$choice" ] && nmcli radio wifi on && notify-send -a Wi-Fi "Wi-Fi turned on"
    exit 0
fi

ssids=()
lines=("󰖪  Turn Wi-Fi off" "󰒓  Advanced settings" "󰑐  Rescan networks")
declare -A seen
while IFS=: read -r inuse signal security ssid; do
    [ -z "$ssid" ] || [ -n "${seen[$ssid]}" ] && continue
    seen[$ssid]=1
    if   [ "$signal" -ge 80 ]; then icon="󰤨"
    elif [ "$signal" -ge 60 ]; then icon="󰤥"
    elif [ "$signal" -ge 40 ]; then icon="󰤢"
    elif [ "$signal" -ge 20 ]; then icon="󰤟"
    else icon="󰤯"; fi
    lock=""; [ -n "$security" ] && [ "$security" != "--" ] && lock=" 󰌾"
    mark=""; [ "$inuse" = "*" ] && mark="  (connected)"
    ssids+=("$ssid|$security")
    lines+=("$icon  $ssid$lock$mark")
done < <(nmcli -t -e no -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan no)

# Use the cached list so the menu opens instantly; refresh in the background
# so it's up to date next time.
nmcli dev wifi rescan >/dev/null 2>&1 &

idx=$(printf '%s\n' "${lines[@]}" | rofi_menu "Wi-Fi" -format i)
[ -z "$idx" ] && exit 0

case "$idx" in
    0) nmcli radio wifi off && notify-send -a Wi-Fi "Wi-Fi turned off"; exit 0 ;;
    1) nm-connection-editor & exit 0 ;;
    2) notify-send -a Wi-Fi -t 2000 "Scanning for networks..."
       nmcli dev wifi list --rescan yes >/dev/null 2>&1
       exec "$0" ;;
esac

entry="${ssids[$((idx - 3))]}"
ssid="${entry%|*}"
security="${entry##*|}"

if nmcli -g NAME connection show | grep -Fxq "$ssid"; then
    out=$(nmcli connection up id "$ssid" 2>&1)
elif [ -n "$security" ] && [ "$security" != "--" ]; then
    pw=$(rofi -dmenu -password -p "Password for $ssid" -theme-str "mainbox { children: [ inputbar ]; } window { width: 520px; }" < /dev/null)
    [ -z "$pw" ] && exit 0
    out=$(nmcli dev wifi connect "$ssid" password "$pw" 2>&1)
else
    out=$(nmcli dev wifi connect "$ssid" 2>&1)
fi

if [ $? -eq 0 ]; then
    notify-send -a Wi-Fi "Connected" "$ssid"
else
    notify-send -u critical -a Wi-Fi "Couldn't connect to $ssid" "$out"
fi
