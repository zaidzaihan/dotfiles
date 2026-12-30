#!/bin/bash
# Streams cava bar heights as a JSON array for the eww visualizer.
# Stop a previous instance (only real `cava` processes using this config).
for p in $(pgrep -x cava); do
    tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | grep -q 'eww/cava/config' && kill "$p"
done
echo "[$(printf '0,%.0s' {1..31})0]"
exec cava -p "$HOME/.config/eww/cava/config" 2>/dev/null | sed -u 's/;$//; s/;/,/g; s/^/[/; s/$/]/'
