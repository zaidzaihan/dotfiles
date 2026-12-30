#!/usr/bin/env python3
"""Print the most vivid colour of an album cover as "r,g,b" (for the visualizer).
Skips greys and near-black/near-white tones; prints nothing if the cover has
no usable colour (the caller then falls back to the wallpaper accent)."""
import sys, colorsys
from PIL import Image

try:
    im = Image.open(sys.argv[1]).convert("RGB").resize((64, 64))
except Exception:
    sys.exit(0)

best, best_score = None, 0.0
for count, (r, g, b) in im.quantize(colors=10, method=Image.Quantize.MEDIANCUT).convert("RGB").getcolors(4096):
    h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    if s < 0.28 or l < 0.12 or l > 0.88:
        continue
    score = count * (s ** 2) * (1 - abs(l - 0.55))
    if score > best_score:
        best, best_score = (h, l, s), score

if best and best_score > 8:
    h, l, s = best
    # make it pop on a desktop: fairly saturated, mid-light
    r, g, b = colorsys.hls_to_rgb(h, min(max(l, 0.55), 0.68), max(s, 0.6))
    print(f"{round(r * 255)},{round(g * 255)},{round(b * 255)}")
