#!/bin/bash
# Lock with the Persona-style hyprlock: wallpaper on the left, diagonal band + accent stripe on the right.
# (Falls back to a blurred screenshot if the wallpaper can't be read.)
pidof hyprlock >/dev/null && exit 0
out="$HOME/.cache/lockscreen-bg.jpg"
bg=$(sed -n 's/^\$hex_bg = //p' ~/.cache/wal/colors-hyprland.conf); bg=${bg:-0B0910}
acc=$(sed -n 's/^\$lk_acc = rgba(\([0-9a-fA-F]\{6\}\).*/\1/p' ~/.cache/wal/colors-hyprland.conf); acc=${acc:-89b4fa}
mon=$(hyprctl monitors -j)
read -r W H top name < <(jq -r '.[0] | "\(.width) \(.height) \(.reserved[1] // 0) \(.name)"' <<<"$mon")
W=${W:-1920}; H=${H:-1080}; top=${top:-0}
# band edge: top at 58% of width, slanting 14 degrees towards the bottom-left
xt=$(( W * 58 / 100 )); dx=$(( H * 249 / 1000 )); xb=$(( xt - dx ))
# left: the current wallpaper (sharp, a bit dimmed); right: band + stripe
wall=$(awww query 2>/dev/null | grep -oP 'image: \K.*' | head -1)
[ -f "$wall" ] || wall=$(cat ~/.cache/current_wallpaper 2>/dev/null)
# the finished background only depends on wallpaper + colours + screen size -> cache it
if [ -f "$wall" ]; then
    key=$(printf '%s %s %s %s %s' "$wall" "$(stat -c %Y "$wall")" "${W}x${H}" "$bg" "$acc" | md5sum | cut -c1-12)
    cached="$HOME/.cache/lock-bg-$key.jpg"
    if [ ! -f "$cached" ]; then
        rm -f "$HOME"/.cache/lock-bg-*.jpg "$HOME"/.cache/lock-wall-*.jpg
        magick "$wall[0]" -resize "${W}x${H}^" -gravity center -extent "${W}x${H}" +repage -modulate 78,108 \
          \( -size "${W}x${H}" -define gradient:direction=east gradient:'rgba(0,0,0,0.5)-rgba(0,0,0,0)' \) -compose over -composite \
          -fill "#${bg}EB" -draw "polygon $xt,0 $W,0 $W,$H $xb,$H" \
          -fill "#${acc}" -draw "polygon $((xt-50)),0 $((xt-28)),0 $((xb-28)),$H $((xb-50)),$H" \
          -quality 92 "$cached" 2>/dev/null
    fi
fi
if [ -f "${cached:-}" ]; then
    cp -f "$cached" "$out"
elif grim -t ppm -o "$name" - 2>/dev/null |
   magick - -resize 12% -blur 0x2.2 -resize "${W}x${H}!" -modulate 55,115 \
     -fill "#${bg}EB" -draw "polygon $xt,0 $W,0 $W,$H $xb,$H" \
     -fill "#${acc}" -draw "polygon $((xt-50)),0 $((xt-28)),0 $((xb-28)),$H $((xb-50)),$H" \
     -quality 92 "$out" 2>/dev/null; then :
else
   magick -size "${W}x${H}" "xc:#${bg}" "$out"
fi
# unlock "shutter": put an identical-looking curtain under the lock, then slide it
# up (Hyprland layer animation) the moment hyprlock exits.
shown="$out"; [ -f "${cached:-}" ] && shown="$cached"
# lock.sh        -> shutter slides DOWN, then the lock fades its text in
# lock.sh --now  -> lock immediately (used before sleep / lid close)
# Animated text: eww draws a copy of the lock text (same layout as hyprlock.conf) that
# slides in on the shutter; hyprlock then appears on top of it, identical, so the
# hand-over can't be seen. On unlock the copy slides out, then the shutter lifts.
i=~/.config/hypr/scripts/lockinfo.sh
acc=$(jq -r '.colors.color4' ~/.cache/wal/colors.json 2>/dev/null); acc=${acc:-#888888}
plate=~/.cache/lock-plate-${acc#\#}.png       # hyprlock's shape: 600x92, accent @ 40%, tilted 3°
[ -s "$plate" ] || magick -size 600x92 "xc:${acc}66" -background none -rotate -3 \
    -gravity center -extent 640x140 "$plate" 2>/dev/null
lkjson() {
    local artimg="" a=$($i art)                 # hyprlock's image: 230px, 6px border, tilted 4°
    if [ -s "$a" ]; then
        artimg=~/.cache/lock-art.png
        magick "$a" -resize 230x230^ -gravity center -extent 230x230 -bordercolor "$acc" -border 6 \
            -background none -rotate -4 -gravity center -extent 280x280 "$artimg" 2>/dev/null || artimg=""
    fi
    jq -nc --arg time "$($i time)" --arg ampm "$($i ampm)" --arg day "$($i day)" \
        --arg jp "$($i jpdate)" --arg greet "$($i greet)" --arg status "$($i status)" \
        --arg title "$($i title)" --arg artist "$($i artist)" --arg artimg "$artimg" --arg plate "$plate" \
        --arg bat "$($i battery)" \
        '{time:$time, ampm:$ampm, day:$day, jp:$jp, greet:$greet, status:$status,
          title:$title, artist:$artist, artimg:$artimg, plate:$plate, bat:$bat}'
}
curtain=0
if eww ping >/dev/null 2>&1; then
    if [ "$1" = "--now" ]; then
        eww update lk="$(lkjson)" curtain_img="$shown" curtain_show=true lk_show=true &&
          eww open lockcurtain --pos "0x-$top" --size "${W}x${H}" --anchor "top left" >/dev/null 2>&1 && curtain=1
    else
        eww update curtain_img="$shown" curtain_show=false lk_show=false &&
          eww open lockcurtain --pos "0x-$top" --size "${W}x${H}" --anchor "top left" >/dev/null 2>&1 && curtain=1
        if [ $curtain = 1 ]; then
            t0=$(date +%s%N)
            eww update curtain_show=true   # shutter slides down (480ms)
            lk=$(lkjson)                   # gather the text while it slides
            left=$(( 420 - ($(date +%s%N) - t0) / 1000000 ))
            [ $left -gt 0 ] && sleep "0.$(printf '%03d' $left)"
            eww update lk="$lk" lk_show=true   # text slides in (420-620ms, staggered)
            sleep 0.65
        fi
    fi
fi
hyprlock
if [ $curtain = 1 ]; then
    eww update lk="$(lkjson)"          # refresh the clock etc. before it shows again
    sleep 0.1
    eww update lk_show=false           # text slides out
    sleep 0.4
    eww update curtain_show=false      # shutter lifts (480ms)
    sleep 0.55
    eww close lockcurtain >/dev/null 2>&1
    eww update curtain_show=true
fi
