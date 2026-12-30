#!/bin/bash
# Now playing for the bar. Hidden when nothing, or only a game tab, is playing
# (see eww/scripts/is-music.sh).
is_music="$HOME/.config/eww/scripts/is-music.sh"
playerctl --follow metadata --format $'{{status}}\x1f{{title}}\x1f{{artist}}' 2>/dev/null |
while IFS=$'\x1f' read -r status title artist; do
    if [ -z "$title" ] || ! "$is_music"; then
        sleep 1                        # may just be a gap between two songs
        "$is_music" || echo '{"text":""}'
        continue
    fi
    [ "$status" = Stopped ] && continue
    jq -nc --arg s "$status" --arg t "$title" --arg a "$artist" '
        def esc: gsub("&"; "&amp;") | gsub("<"; "&lt;") | gsub(">"; "&gt;");
        (if ($t | length) > 26 then $t[:25] + "…" else $t end | esc) as $short |
        {text: (if $s == "Playing" then "󰎈  \($short)" else "󰏤  <i>\($short)</i>" end),
         class: ($s | ascii_downcase),
         tooltip: "\($t | esc)\n\($a | esc)\n\nclick: play / pause   scroll: next / previous"}'
done
