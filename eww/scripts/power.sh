#!/bin/bash
# Persona-style power menu (eww windows "powermenu-bg" + "powermenu").
#   power.sh toggle | up | down | run [index] | close
# While open, Hyprland submap "power" maps ↑/↓/j/k, Enter/Space, Esc to this script.
N=5
sel() { eww get pm_sel 2>/dev/null || echo 0; }

close() {
    eww update pm_open=false                # slabs slide out
    hyprctl dispatch 'hl.dsp.submap("reset")' >/dev/null
    sleep 0.28; eww close powermenu powermenu-bg >/dev/null 2>&1   # then Hyprland fades the rest
}

# Screen-sized copy of the current wallpaper, made once per wallpaper
# (apply-theme.sh pre-builds it, so opening the menu stays instant).
wall() {
    local wp img
    wp=$(jq -r .wallpaper ~/.cache/wal/colors.json 2>/dev/null)
    [ -f "$wp" ] || return
    img="$HOME/.cache/pm-wall-$(printf '%s' "$wp" | md5sum | cut -c1-12).png"
    if [ ! -s "$img" ]; then
        rm -f ~/.cache/pm-wall-*.png
        magick "$wp" -resize 1920x1080^ -gravity center -extent 1920x1080 "$img"
    fi
    echo "$img"
}

case "$1" in
  toggle)
    open=$(eww active-windows)
    if grep -q '^powermenu' <<<"$open"; then close; exit; fi
    grep -qE '^(todo-popup|cheatsheet):' <<<"$open" && "$(dirname "$0")/popup.sh" close
    eww update pm_sel=0 pm_open=false pm_uptime="$(uptime -p | sed 's/^up //')" pm_wall="$(wall)"
    eww open-many powermenu-bg powermenu
    hyprctl dispatch 'hl.dsp.submap("power")' >/dev/null
    eww update pm_open=true ;;             # slabs slide in (staggered revealers)
  up)   eww update pm_sel=$(( ($(sel) + N - 1) % N )) ;;
  down) eww update pm_sel=$(( ($(sel) + 1) % N )) ;;
  close) close ;;
  wall)  wall ;;
  run)
    i=${2:-$(sel)}
    close
    case "$i" in
      0) ~/.config/hypr/scripts/lock.sh ;;
      1) systemctl suspend ;;
      2) hyprctl dispatch 'hl.dsp.exit()' ;;
      3) systemctl reboot ;;
      4) systemctl poweroff ;;
    esac ;;
esac
