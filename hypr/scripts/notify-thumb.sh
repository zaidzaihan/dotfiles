#!/bin/bash
# Print a path to a small (128px) thumbnail of an image, for notification icons.
# Passing full-size wallpapers to notify-send made mako hold 100+ MB of RAM.
out="$HOME/.cache/notify-thumb.png"
magick "$1" -thumbnail 128x128^ -gravity center -extent 128x128 "$out" 2>/dev/null && echo "$out" || echo "$1"
