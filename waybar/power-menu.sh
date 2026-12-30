#!/bin/bash
# Power menu (bar power button) in the same rofi glass style as Wi-Fi / Bluetooth.
pkill -x rofi && exit 0
up=$(uptime -p | sed 's/^up //')
choice=$(printf '%s\n' \
    "󰌾  Lock" \
    "󰤄  Sleep" \
    "󰍃  Log out" \
    "󰜉  Restart" \
    "󰐥  Shut down" |
  rofi -dmenu -i -p "Power" -mesg "up $up" \
       -theme-str 'listview { lines: 5; } window { width: 360px; } mainbox { children: [ message, listview ]; }')
case "$choice" in
  *Lock)       pidof hyprlock || hyprlock ;;
  *Sleep)      systemctl suspend ;;
  *"Log out")  hyprctl dispatch 'hl.dsp.exit()' ;;
  *Restart)    systemctl reboot ;;
  *"Shut down") systemctl poweroff ;;
esac
