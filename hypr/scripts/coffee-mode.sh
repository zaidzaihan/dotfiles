#!/bin/bash
# Coffee mode: if you're idle on an EMPTY desktop (no windows on the current
# workspace), switch the music widget to big mode to show off what's playing.
# Never switches workspaces, so reading/watching something is never interrupted.
# Called by hypridle:  coffee-mode.sh on | off
STATE="$HOME/.cache/coffee-mode"

case "$1" in
    on)
        [ -f "$STATE" ] && exit 0
        # Only on an empty desktop
        [ "$(hyprctl activeworkspace -j | jq -r .windows)" = "0" ] || exit 0
        # Only if music is playing (not a game tab)
        "$HOME/.config/eww/scripts/is-music.sh" || exit 0
        [ "$(playerctl status 2>/dev/null)" = "Playing" ] || exit 0
        eww get music_big > "$STATE" 2>/dev/null || echo false > "$STATE"
        eww update music_big=true
        ;;
    off)
        [ -f "$STATE" ] || exit 0
        big=$(cat "$STATE"); rm -f "$STATE"
        eww update music_big="${big:-false}"
        ;;
esac
