#!/bin/bash
# Succeeds if the current media player is playing music, not just making sound.
# Browsers report every tab with audio (games, random pages). Real songs and
# videos come with an artist; a game tab only has its page title.
# Other players (VLC...) always count, since local files may have no tags.
IFS=$'\x1f' read -r player artist < <(playerctl metadata --format $'{{playerName}}\x1f{{artist}}' 2>/dev/null)
[ -n "$player" ] || exit 1
case "$player" in
    chrom*|firefox*|brave*|vivaldi*|edge*|opera*) [ -n "$artist" ] ;;
esac
