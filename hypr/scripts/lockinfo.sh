#!/bin/bash
# Text/image sources for the Persona-style hyprlock. Must exit quickly.
export LC_TIME=en_US.UTF-8
esc() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }
is_music="$HOME/.config/eww/scripts/is-music.sh"   # ignores game tabs
case "$1" in
  time)   date +'%I:%M' ;;
  ampm)   date +'%p' ;;
  day)    date +'%A' | tr a-z A-Z ;;
  jpdate) jw=(日 月 火 水 木 金 土); echo "$(date +%-m)月$(date +%-d)日  ${jw[$(date +%w)]}曜日   ·   $(date +'%d %B %Y' | tr a-z A-Z)" ;;
  greet)  h=$(date +%-H)
          if   [ $h -lt 5 ];  then g="still up? get some rest"
          elif [ $h -lt 12 ]; then g="good morning"
          elif [ $h -lt 18 ]; then g="good afternoon"
          else g="good evening"; fi
          echo "$g, $(getent passwd "$USER" | cut -d: -f5 | cut -d, -f1 | awk '{print $1}')" ;;
  status) s=$("$is_music" && playerctl status 2>/dev/null)
          case "$s" in Playing) echo "N O W   P L A Y I N G";; Paused) echo "P A U S E D";; *) echo "";; esac ;;
  title)  "$is_music" && playerctl metadata title 2>/dev/null | cut -c1-34 | esc ;;
  artist) "$is_music" && playerctl metadata artist 2>/dev/null | cut -c1-40 | esc ;;
  art)    "$is_music" && timeout 1 eww get music 2>/dev/null | jq -r '.art // empty' ;;
  battery) b=/sys/class/power_supply/BAT1; c=$(cat $b/capacity 2>/dev/null); st=$(cat $b/status 2>/dev/null)
          [ -n "$c" ] && echo "$([ "$st" = Charging ] && echo '󰂄' || echo '󰁹')  $c%" ;;
esac
