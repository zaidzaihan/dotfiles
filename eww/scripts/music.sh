#!/bin/bash
# Streams the current media player's state as JSON for eww.
# During a track switch, players briefly report an empty song or "Stopped";
# the widget keeps showing the previous song until the next one arrives,
# so it never flickers or disappears.
CACHE="$HOME/.cache/eww-art"
mkdir -p "$CACHE"

# Chrome only exposes 150x150 covers. Look the song up on Deezer, then Apple
# (both free, no account) for a 1000x1000 version, but only use it if it LOOKS
# like Chrome's cover (images are compared), so a wrong match (remix, other
# album) is never shown. Set HIRES_COVERS=0 to turn this off (it sends artist +
# title to Deezer/Apple).
HIRES_COVERS=1
similar() {   # $1 $2 image paths -> success if they look alike
    local d
    d=$(magick compare -metric RMSE \
          <(magick "$1" -resize 32x32! -colorspace sRGB png:-) \
          <(magick "$2" -resize 32x32! -colorspace sRGB png:-) null: 2>&1 |
        grep -oP '\(\K[0-9.e-]+')
    awk -v d="${d:-1}" 'BEGIN { exit !(d < 0.12) }'
}
hires_cover() {   # $1 artist, $2 title, $3 Chrome's cover -> prints a local path or nothing
    local key f url thumb
    key=$(printf '%s|%s' "$1" "$2" | md5sum | cut -d' ' -f1)
    f="$CACHE/hi-$key.jpg"
    [ -s "$f" ] && { echo "$f"; return; }
    [ -f "$CACHE/miss-$key" ] && return          # looked up before, nothing matched
    if [ ! -s "$3" ]; then
        # No real cover from the player (e.g. Chrome sent its own logo): accept
        # only a result whose artist AND title match exactly (case-insensitive).
        url=$( {
            curl -sfG --max-time 6 https://api.deezer.com/search --data-urlencode "q=$1 $2" |
            jq -r --arg a "$1" --arg t "$2" '
              ($a | ascii_downcase | split(",")[0] | gsub("^ +| +$"; "")) as $artist |
              [.data[] | select((.artist.name | ascii_downcase) == $artist and
                                (.title | ascii_downcase) == ($t | ascii_downcase))][0].album.cover_xl // empty'
            curl -sfG --max-time 6 https://itunes.apple.com/search \
                --data-urlencode "term=$1 $2" -d entity=song -d limit=15 |
            jq -r --arg a "$1" --arg t "$2" '
              ($a | ascii_downcase | split(",")[0] | gsub("^ +| +$"; "")) as $artist |
              [.results[] | select((.artistName | ascii_downcase) == $artist and
                                   (.trackName | ascii_downcase) == ($t | ascii_downcase))][0].artworkUrl100
              // empty | sub("100x100bb"; "1000x1000bb")'
        } 2>/dev/null | head -n1 )
        if [ -n "$url" ] && curl -sf --max-time 10 -o "$f" "$url"; then echo "$f"; return; fi
        rm -f "$f"; touch "$CACHE/miss-$key"; return
    fi
    thumb="$CACHE/tmp-thumb.jpg"
    # Candidates as "thumbnail-url full-size-url": Deezer first, then Apple (US, JP)
    while read -r small big; do
        curl -sf --max-time 5 -o "$thumb" "$small" || continue
        if similar "$3" "$thumb" && curl -sf --max-time 10 -o "$f" "$big"; then
            rm -f "$thumb"; echo "$f"; return
        fi
    done < <(
        {
            curl -sfG --max-time 6 https://api.deezer.com/search --data-urlencode "q=$1 $2" |
            jq -r --arg a "$1" '
              ($a | ascii_downcase | split(",")[0] | gsub("^ +| +$"; "")) as $artist |
              # artist-name matches first, then the other top results (names can be
              # written differently, e.g. Yorushika / ヨルシカ); the image check decides
              ([.data[] | select(.artist.name | ascii_downcase | contains($artist))] + .data[:4])
              | map("\(.album.cover_medium) \(.album.cover_xl)") | reduce .[] as $x ([]; if index([$x]) then . else . + [$x] end) | .[:6][]'
            for country in US JP; do
                curl -sfG --max-time 6 https://itunes.apple.com/search \
                    --data-urlencode "term=$1 $2" -d entity=song -d limit=15 -d country=$country |
                jq -r --arg a "$1" '
                  ($a | ascii_downcase | split(",")[0] | gsub("^ +| +$"; "")) as $artist |
                  ([.results[] | select(.artistName | ascii_downcase | contains($artist))] + .results[:4])
                  | map("\(.artworkUrl100) \(.artworkUrl100 | sub("100x100bb"; "1000x1000bb"))")
                  | reduce .[] as $x ([]; if index([$x]) then . else . + [$x] end) | .[:6][]'
            done
        } 2>/dev/null
    )
    rm -f "$thumb" "$f"; touch "$CACHE/miss-$key"
}

none='{"status":"None","title":"","artist":"","art":"","color":""}'
# accent colour for the visualizer: the cover's most vivid colour, else the wallpaper accent
wal_rgb() { jq -r '.colors.color4' ~/.cache/wal/colors.json 2>/dev/null |
            sed 's/#//' | awk '{printf "%d,%d,%d", strtonum("0x" substr($0,1,2)), strtonum("0x" substr($0,3,2)), strtonum("0x" substr($0,5,2))}'; }
color_art=""; color=""
CHROME_ICON="$HOME/.cache/eww-chrome-icon.png"   # reference copy of Chrome's logo

last="$none"
echo "$none"

playerctl --follow metadata --format $'{{status}}\x1f{{artist}}\x1f{{title}}\x1f{{mpris:artUrl}}' 2>/dev/null |
while IFS=$'\x1f' read -r status artist title url; do
    # A game or other noisy tab, not music: hide (after a moment, in case it is
    # only a gap between two songs)
    if [ -n "$title" ] && ! "$(dirname "$0")/is-music.sh"; then
        sleep 1
        "$(dirname "$0")/is-music.sh" || { last="$none"; echo "$none"; }
        continue
    fi

    # Empty update: hide only if the player is really gone
    if [ -z "$title" ]; then
        sleep 1
        playerctl status >/dev/null 2>&1 || { last="$none"; echo "$none"; }
        continue
    fi

    # "Stopped" mid-switch: ignore it and keep showing the previous song
    # until the next one arrives. (Closing the player still hides the widget.)
    if [ "$status" = "Stopped" ] && [ "$last" != "$none" ]; then
        continue
    fi

    art=""; noart=0
    case "$url" in
        file://*) art="${url#file://}"
                  # Chrome sends its own logo when the site gives no artwork
                  if [ -s "$CHROME_ICON" ] && similar "$art" "$CHROME_ICON"; then art=""; noart=1; fi ;;
        /*)       art="$url" ;;
        http*)
            f="$CACHE/$(printf '%s' "$url" | md5sum | cut -d' ' -f1)"
            [ -s "$f" ] || curl -sf --max-time 10 -o "$f" "$url"
            [ -s "$f" ] && art="$f"
            # keep the cache small: only the 20 newest covers
            ls -t "$CACHE" | tail -n +81 | sed "s|^|$CACHE/|" | xargs -r rm -f ;;
    esac

    if [ "$HIRES_COVERS" = 1 ]; then
        hi=$(hires_cover "$artist" "$title" "$art")
        [ -n "$hi" ] && art="$hi"
    fi

    # Some players send the new title before its cover: keep the old cover
    # until the new one arrives rather than flashing an empty square.
    if [ "$noart" = 0 ] && { [ -z "$art" ] || [ ! -s "$art" ]; }; then
        art=$(printf '%s' "$last" | jq -r '.art')
    fi

    if [ "$art" != "$color_art" ]; then
        color=$(python3 -I "$(dirname "$0")/vivid.py" "$art" 2>/dev/null)
        [ -n "$color" ] || color=$(wal_rgb)
        color_art="$art"
    fi

    last=$(jq -nc --arg s "$status" --arg a "$artist" --arg t "$title" --arg p "$art" --arg c "$color" \
        '{status:$s, artist:$a, title:$t, art:$p, color:$c}')
    echo "$last"
done
