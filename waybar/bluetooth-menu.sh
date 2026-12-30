#!/bin/bash
# Bluetooth menu: rofi on top of bluetoothctl (same look as the Wi-Fi menu)

# Size the menu to its items (max 8) so short menus don't leave empty space
menu() {
    local items n
    items=$(cat)
    n=$(printf '%s\n' "$items" | wc -l); [ "$n" -gt 8 ] && n=8
    printf '%s\n' "$items" | rofi -dmenu -i -p "$1" -format i -theme-str "listview { lines: $n; }" "${@:2}"
}

# Clicking the icon again closes the menu
pkill -x rofi && exit 0

note() { notify-send -a Bluetooth "$@"; }

if [ "$(bluetoothctl show | awk '/Powered:/ {print $2}')" != "yes" ]; then
    c=$(printf '󰂯  Turn Bluetooth on\n󰒓  Bluetooth settings' | menu "Bluetooth")
    case "$c" in
        0) bluetoothctl power on >/dev/null && note "Bluetooth on"; exec "$0" ;;
        1) blueman-manager & ;;
    esac
    exit 0
fi

icon_for() {
    case "$1" in
        audio-headset|audio-headphones) echo "󰋋" ;;
        audio-card)                     echo "󰓃" ;;
        input-keyboard)                 echo "󰌌" ;;
        input-mouse)                    echo "󰍽" ;;
        input-gaming)                   echo "󰊴" ;;
        phone)                          echo "󰏲" ;;
        computer)                       echo "󰌢" ;;
        *)                              echo "󰂯" ;;
    esac
}

lines=("󰂲  Turn Bluetooth off" "󰑐  Scan for new devices" "󰒓  Bluetooth settings")
macs=()
kinds=()

# Paired devices first (connected ones marked, with battery if reported)
while read -r _ mac name; do
    info=$(bluetoothctl info "$mac")
    icon=$(icon_for "$(awk '/Icon:/ {print $2}' <<<"$info")")
    mark=""
    if grep -q 'Connected: yes' <<<"$info"; then
        bat=$(grep -oP 'Battery Percentage:.*\(\K[0-9]+' <<<"$info")
        mark="  (connected${bat:+, $bat%})"
    fi
    macs+=("$mac"); kinds+=("paired")
    lines+=("$icon  $name$mark")
done < <(bluetoothctl devices Paired)

# Nearby unpaired devices found by the last scan (skip ones with no real name)
paired=$(bluetoothctl devices Paired | awk '{print $2}')
while read -r _ mac name; do
    grep -qx "$mac" <<<"$paired" && continue
    [[ "$name" =~ ^([0-9A-F]{2}-){5}[0-9A-F]{2}$ ]] && continue
    icon=$(icon_for "$(bluetoothctl info "$mac" | awk '/Icon:/ {print $2}')")
    macs+=("$mac"); kinds+=("new")
    lines+=("$icon  $name  (pair)")
done < <(bluetoothctl devices)

idx=$(printf '%s\n' "${lines[@]}" | menu "Bluetooth")
[ -z "$idx" ] && exit 0

case "$idx" in
    0) bluetoothctl power off >/dev/null && note "Bluetooth off"; exit 0 ;;
    1) note -t 9000 "Scanning for devices..." "Make sure your device is in pairing mode."
       bluetoothctl --timeout 8 scan on >/dev/null 2>&1
       exec "$0" ;;
    2) blueman-manager & exit 0 ;;
esac

i=$((idx - 3))
mac="${macs[$i]}"
name=$(bluetoothctl info "$mac" | awk -F': ' '/Name:/ {print $2; exit}')

if [ "${kinds[$i]}" = "new" ]; then
    note "Pairing with $name..."
    if bluetoothctl pair "$mac" >/dev/null 2>&1 && bluetoothctl trust "$mac" >/dev/null 2>&1 \
       && bluetoothctl connect "$mac" >/dev/null 2>&1; then
        note "Connected" "$name"
    else
        note -u critical "Couldn't pair with $name" "Put it in pairing mode and try again."
    fi
elif bluetoothctl info "$mac" | grep -q 'Connected: yes'; then
    bluetoothctl disconnect "$mac" >/dev/null 2>&1 && note "Disconnected" "$name"
else
    note "Connecting to $name..."
    if bluetoothctl connect "$mac" >/dev/null 2>&1; then
        note "Connected" "$name"
    else
        note -u critical "Couldn't connect to $name" "Is it turned on and nearby?"
    fi
fi
