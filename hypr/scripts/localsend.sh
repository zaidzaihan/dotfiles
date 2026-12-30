#!/bin/bash
# Open LocalSend, or bring its window forward if it's already running.
# (Floating, centred and sized by the windowrules in hyprland.lua.)
addr=$(hyprctl clients -j | jq -r '[.[] | select(.class | test("localsend"; "i"))][0].address // empty')
if [ -n "$addr" ]; then
    hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })" >/dev/null
else
    setsid -f localsend >/dev/null 2>&1
fi
