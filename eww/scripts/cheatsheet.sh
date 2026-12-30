#!/bin/bash
# Build the cheat sheet JSON from Hyprland's live binds (descriptions set
# in ~/.config/hypr/keybinds.lua, format "Category|Description|optional key label").
hyprctl binds -j | python3 -I -c '
import sys, json
MODS = [(64, "Super"), (4, "Ctrl"), (8, "Alt"), (1, "Shift")]
KEYS = {"space": "Space", "backslash": "⧵", "escape": "Esc", "print": "PrtSc",
        "left": "←", "right": "→", "up": "↑", "down": "↓"}
ORDER = ["Apps", "Tasks & music", "Look", "Windows", "Workspaces", "System"]
cats, seen = {}, set()
for b in json.load(sys.stdin):
    if b.get("submap") or not b.get("has_description"): continue
    parts = b["description"].split("|")
    if len(parts) < 2: continue
    cat, desc = parts[0], parts[1]
    label = parts[2] if len(parts) > 2 else " + ".join(
        [n for m, n in MODS if b["modmask"] & m] + [KEYS.get(b["key"].lower(), b["key"].upper() if len(b["key"]) == 1 else b["key"])])
    if (cat, desc) in seen: continue
    seen.add((cat, desc))
    cats.setdefault(cat, []).append({"keys": label, "desc": desc})
names = sorted(cats, key=lambda c: ORDER.index(c) if c in ORDER else 99)
LAYOUT = [["Apps", "Tasks & music", "Look"], ["Windows"], ["Workspaces", "System"]]
cols = [[{"name": c, "items": cats[c]} for c in col if c in cats] for col in LAYOUT]
cols[2] += [{"name": c, "items": cats[c]} for c in names if not any(c in col for col in LAYOUT)]
print(json.dumps({"cols": cols}))
'
