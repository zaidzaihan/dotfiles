#!/usr/bin/env python3
"""Streams the current lyric line as JSON for the eww lyrics widget.

Timed lyrics come from LRCLIB (lrclib.net: free, no account). Only the song's
artist, title and length are sent; results are cached in ~/.cache/eww-lyrics.
Output: {"show":bool, "slot":0|1, "a":str, "b":str, "next":str}
The current line alternates between slots a and b so eww can animate the old
line out while the new one slides in.
"""
import hashlib, json, os, re, subprocess, sys, threading, time
import urllib.parse, urllib.request

CACHE = os.path.expanduser("~/.cache/eww-lyrics")
LEAD = 0.25          # show a line this many seconds early (covers polling delay)
TICK = 0.2
HOLD = 3.0           # keep a line this long past its "ends here" marker (often too early)
MIN_BREAK = 5.0      # breaks shorter than this never show the note: the line just stays
os.makedirs(CACHE, exist_ok=True)

def http_json(path, params):
    url = "https://lrclib.net/api/" + path + "?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={"User-Agent": "eww-lyrics/1.0"})
    try:
        with urllib.request.urlopen(req, timeout=8) as r:
            return json.load(r)
    except Exception:
        return None

def parse_lrc(text):
    lines = []
    for raw in text.splitlines():
        stamps = re.findall(r"\[(\d+):(\d+(?:\.\d+)?)\]", raw)
        words = re.sub(r"\[[^\]]*\]", "", raw).strip()
        for m, s in stamps:
            lines.append((int(m) * 60 + float(s), words))
    return sorted(lines)

def hold(lines):
    """Blank entries mark where a line ends. Skip those before short breaks, delay the rest."""
    out = []
    for i, (ts, words) in enumerate(lines):
        if not words and out:
            if not out[-1][1]:
                continue
            nxt = next((t for t, w in lines[i + 1:] if w), None)
            if nxt is not None and nxt - ts < MIN_BREAK:
                continue
            ts += HOLD
        out.append((ts, words))
    return out

def clean(title):
    t = re.sub(r"\s*[\(\[][^)\]]*(official|video|audio|lyric|visuali[sz]er|mv|hd|4k|remaster)[^)\]]*[\)\]]", "", title, flags=re.I)
    t = re.sub(r"\s*[\(\[]?\s*(feat\.?|ft\.?)\s.*$", "", t, flags=re.I)
    return t.strip() or title

def pick(results, length):
    if not isinstance(results, list):
        results = [results] if isinstance(results, dict) else []
    good = [r for r in results if r and r.get("syncedLyrics")]
    for tol in (4, 12):
        for r in good:
            if not length or abs((r.get("duration") or 0) - length) <= tol:
                return r["syncedLyrics"]
    return None

def fetch(artist, title, length):
    artist = re.sub(r"\s+-\s+Topic$", "", artist)
    first = re.split(r",|&| x | feat\.? | ft\.? ", artist)[0].strip()
    ctitle = clean(title)
    tries = [
        ("get",    {"artist_name": artist, "track_name": title, "duration": round(length)}),
        ("search", {"artist_name": first, "track_name": ctitle}),
        ("search", {"q": f"{first} {ctitle}"}),
    ]
    if " - " in ctitle:   # YouTube style "Artist - Song" titles
        a, t = ctitle.split(" - ", 1)
        tries.append(("search", {"artist_name": a.strip(), "track_name": clean(t)}))
    reached = False
    for path, params in tries:
        res = http_json(path, params)
        reached = reached or res is not None
        lrc = pick(res, length)
        if lrc:
            return parse_lrc(lrc)
    return [] if reached else None     # None: offline, try again next time

lyrics = {}          # key -> list of (time, line), or None while loading
def load(key, artist, title, length):
    f = os.path.join(CACHE, key + ".json")
    try:
        with open(f) as fh:
            lyrics[key] = hold([tuple(x) for x in json.load(fh)])
            return
    except Exception:
        pass
    lines = fetch(artist, title, length)
    if lines is None:              # no connection: retry when the song comes back
        lyrics.pop(key, None)
        return
    lyrics[key] = hold(lines)
    with open(f, "w") as fh:       # misses are cached too, so each song is looked up once
        json.dump(lines, fh)

import unicodedata
def fit(text, big, small, width):
    """font size (px) so the line fits `width`: wide (CJK) chars ~1em, others ~0.56em"""
    units = sum(1.0 if unicodedata.east_asian_width(c) in "WF" else 0.56 for c in text) or 1
    return max(small, min(big, int(width / units)))

def player():
    try:
        out = subprocess.run(
            ["playerctl", "metadata", "--format",
             "{{status}}\t{{artist}}\t{{title}}\t{{mpris:length}}\t{{position}}"],
            capture_output=True, text=True, timeout=2).stdout.rstrip("\n")
        status, artist, title, length, pos = out.split("\t")
        return status, artist, title, int(length or 0) / 1e6, int(pos or 0) / 1e6
    except Exception:
        return None

state = {"show": False, "slot": 0, "a": "", "b": "", "next": "", "as": 40, "bs": 40, "ns": 19}
last_out = None
cur_key, cur_idx = None, None

def emit():
    global last_out
    out = json.dumps(state, ensure_ascii=False)
    if out != last_out:
        print(out, flush=True)
        last_out = out

emit()
while True:
    p = player()
    show = False
    if p and p[1] and p[2] and p[0] in ("Playing", "Paused"):
        status, artist, title, length, pos = p
        key = hashlib.md5(f"{artist}|{title}".encode()).hexdigest()
        if key != cur_key:
            cur_key, cur_idx = key, None
            if key not in lyrics:
                lyrics[key] = None
                threading.Thread(target=load, args=(key, artist, title, length), daemon=True).start()
        lines = lyrics.get(key)
        if lines:
            show = True
            t = pos + LEAD
            idx = -1
            for i, (ts, _) in enumerate(lines):
                if ts <= t: idx = i
                else: break
            if idx != cur_idx:
                cur_idx = idx
                text = lines[idx][1] if idx >= 0 else ""
                if idx >= 0 and not text:
                    text = "♪"
                nxt = lines[idx + 1][1] if idx + 1 < len(lines) else ""
                state["slot"] ^= 1
                k = "ab"[state["slot"]]
                state[k], state[k + "s"] = text, fit(text, 40, 22, 1090)
                state["next"], state["ns"] = nxt, fit(nxt, 19, 13, 1090)
    else:
        cur_key, cur_idx = None, None
    state["show"] = show
    emit()
    time.sleep(TICK)
