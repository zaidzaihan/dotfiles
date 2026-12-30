#!/bin/bash
# Playback progress as JSON for the music widget: {"pct":0-100,"pos":"m:ss","len":"m:ss"}
pos=$(playerctl position 2>/dev/null)
len=$(playerctl metadata mpris:length 2>/dev/null)
if [ -n "$pos" ] && [ -n "$len" ] && [ "$len" -gt 0 ] 2>/dev/null; then
    awk -v p="$pos" -v l="$len" 'BEGIN {
        L = l / 1000000; if (p > L) p = L
        printf "{\"pct\":%d,\"pos\":\"%d:%02d\",\"len\":\"%d:%02d\"}\n", p * 100 / L, p / 60, p % 60, L / 60, L % 60
    }'
else
    echo '{"pct":0,"pos":"0:00","len":"0:00"}'
fi
