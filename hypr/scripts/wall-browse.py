#!/usr/bin/python3 -I
"""Super+Shift+A: browse Wallhaven wallpapers as a grid of small previews (~20 KB each).
Type words + Enter to search (typos are corrected), pick a picture to apply it.
Only the picked wallpaper is downloaded in full. Same safe-for-work rules as random-wall.sh."""
import difflib, fcntl, json, os, subprocess, sys, time, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HOME = Path.home()
DIR = HOME / "Pictures/Wallpaper/fetched"
THUMBS = HOME / ".cache/wall-thumbs"
HS = HOME / ".config/hypr/scripts"
EXCLUDE = "-ecchi -swimwear -bikini -lingerie -underwear -cleavage -panties -bathing"
MAX_MB = 12
# common search words, used only to repair typos when a search finds nothing
WORDS = """abstract aesthetic airplane anime animals architecture art astronaut aurora autumn beach bird black blue
bridge building butterfly car castle cat cherry blossom city cityscape clouds cyberpunk dark desert digital dog dragon
earth fantasy field fire fish flowers fog forest galaxy game ghibli gradient grass green horse house illustration island
japan japanese kyoto lake landscape leaves light lighthouse lofi manga midnight minimal minimalism minimalist moon
moonlight motorcycle mountain mountains nature nebula neon night nightscape ocean orange painting paris pastel pixel
planet purple rain rainbow red retro river road robot rocks samurai sakura scenery sea sky skyline skyscraper snow space
spaceship stars street summer sunrise sunset sword temple tokyo train trees tropical universe vaporwave village
warrior water waterfall waves white wolf winter wood""".split()

def notify(msg, body="", *extra):
    subprocess.run(["notify-send", "-a", "Wallpaper", "-t", "2500", *extra, msg, body])

class Busy:
    """One notification that stays up while something is running (updated in place)."""
    id = None
    def show(self, msg, body="", percent=None):
        cmd = ["notify-send", "-a", "Wallpaper", "-c", "progress", "-p"]
        if self.id: cmd += ["-r", self.id]
        if percent is not None: cmd += ["-h", f"int:value:{percent}"]
        self.id = subprocess.run([*cmd, msg, body], capture_output=True, text=True).stdout.strip() or self.id
    def hide(self):
        if self.id: subprocess.run(["makoctl", "dismiss", "-n", self.id], capture_output=True)
        self.id = None
busy = Busy()

def get(url, timeout=15):
    req = urllib.request.Request(url, headers={"User-Agent": "curl/8"})
    with urllib.request.urlopen(req, timeout=timeout) as r: return r.read()

def fetch(query, page, seed):
    p = {"q": f"{query} {EXCLUDE}".strip(), "categories": "111", "purity": "100", "atleast": "1920x1080",
         "ratios": "16x9", "page": page, "sorting": "relevance" if query else "random"}
    if seed: p["seed"] = seed
    r = json.loads(get("https://wallhaven.cc/api/v1/search?" + urllib.parse.urlencode(p)))
    r["data"] = [x for x in r["data"] if x["purity"] == "sfw" and x["file_size"] < MAX_MB * 1_000_000]
    return r

def repair(query):
    return " ".join((difflib.get_close_matches(w.lower(), WORDS, 1, 0.7) or [w])[0] for w in query.split())

def search(query, page=1, seed=None):
    r = fetch(query, page, seed)
    if not r["data"] and query and page == 1 and (fixed := repair(query)) != query.lower():
        r2 = fetch(fixed, 1, None)
        if r2["data"]: return fixed, r2
    return query, r

def thumb(x):
    f = THUMBS / f"{x['id']}.jpg"
    if not f.exists():
        try:
            tmp = f.with_suffix(".part"); tmp.write_bytes(get(x["thumbs"]["large"], 10)); tmp.rename(f)
        except OSError: return None
    return f

THEME = """window { width: 1240px; }
listview { columns: 4; lines: 3; spacing: 10px; flow: horizontal; fixed-columns: true; }
element { orientation: vertical; padding: 8px; spacing: 6px; border: 2px; border-radius: 14px; }
element selected.normal { border-color: @accent; }
element-icon { size: 158px; horizontal-align: 0.5; border-radius: 8px; }
element-text { horizontal-align: 0.5; font: "Maple Mono 10"; text-color: @fg-dim; }
entry { placeholder: "type to search, Enter to go"; }"""

def pick(query, items, page, more):
    # row text is an invisible character, so typing a search never half-matches the size labels
    rows = []
    for x, t in items:
        label = f"{x['resolution']}  ·  {x['file_size']/1e6:.1f} MB"
        rows.append(f"\u2063\0display\x1f{label}" + (f"\x1ficon\x1f{t}" if t else ""))
    if more: rows.append("\u2063\0display\x1fmore  →\x1ficon\x1fgo-next")
    r = subprocess.run(["rofi", "-dmenu", "-i", "-show-icons", "-format", "i|f", "-p", query or "random",
                        "-theme-str", THEME], input="\n".join(rows), text=True, capture_output=True)
    if r.returncode: return None, ""
    i, _, typed = r.stdout.rstrip("\n").partition("|")
    return int(i or -1), typed.strip()

def apply(x):
    mb = x["file_size"] / 1e6
    busy.show("Downloading wallpaper...", f"{x['resolution']}, {mb:.1f} MB", 0)
    DIR.mkdir(parents=True, exist_ok=True)
    f = DIR / os.path.basename(x["path"]); tmp = f.with_name(f.name + ".part")
    try:
        req = urllib.request.Request(x["path"], headers={"User-Agent": "curl/8"})
        done, last = 0, time.time()
        with urllib.request.urlopen(req, timeout=20) as r, open(tmp, "wb") as out:
            while chunk := r.read(65536):
                out.write(chunk); done += len(chunk)
                if time.time() - last > 0.5:
                    last = time.time()
                    busy.show("Downloading wallpaper...", f"{done/1e6:.1f} of {mb:.1f} MB", min(99, int(done / x["file_size"] * 100)))
        if done != x["file_size"]: raise OSError("the download was cut short")
    except OSError as e:
        tmp.unlink(missing_ok=True); busy.hide(); notify("Download failed", str(e), "-u", "critical"); return
    busy.show("Applying wallpaper...", "recolouring the desktop", 100)
    tmp.rename(f)
    (HOME / ".cache/current_wallpaper").write_text(f"{f}\n")
    for old in DIR.iterdir():                       # keep only the current download, like Super+A
        if old.is_file() and old != f: old.unlink()
    subprocess.run(["awww", "img", str(f), "--transition-type", "grow", "--transition-fps", "120",
                    "--transition-pos", "0.5,0.5", "--transition-duration", "1.2"])
    subprocess.run([str(HS / "apply-theme.sh"), str(f)])
    t = subprocess.run([str(HS / "notify-thumb.sh"), str(f)], capture_output=True, text=True).stdout.strip()
    busy.hide()
    notify("New wallpaper", "Super + Ctrl + A keeps it", *(["-i", t] if t else []))

def main():
    if subprocess.run(["pkill", "-x", "rofi"]).returncode == 0: return      # shortcut again = close
    THUMBS.mkdir(parents=True, exist_ok=True)
    lock = open(THUMBS / ".lock", "w")
    try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError: return                          # already loading; its notification is on screen
    for f in THUMBS.iterdir():
        if time.time() - f.stat().st_mtime > 3 * 86400: f.unlink()          # forget previews after 3 days
    query, page, seed = " ".join(sys.argv[1:]), 1, None
    while True:
        what = f"Searching for \u201c{query}\u201d..." if query else "Fetching random wallpapers..."
        busy.show(what, f"page {page}" if page > 1 else "asking Wallhaven")
        try: query, r = search(query, page, seed)
        except (OSError, ValueError) as e:
            busy.hide(); notify("Couldn't reach Wallhaven", str(e), "-u", "critical"); return
        if not r["data"]:
            notify("Nothing found", f"{query} \u2014 showing random ones instead"); query, page, seed = "", 1, None
            if not (r := search("")[1])["data"]: return
        seed = r["meta"].get("seed")
        busy.show(f"Searching for \u201c{query}\u201d..." if query else what, f"loading {len(r['data'])} previews")
        with ThreadPoolExecutor(8) as ex: items = list(zip(r["data"], ex.map(thumb, r["data"])))
        busy.hide()
        i, typed = pick(query, items, page, page < r["meta"]["last_page"])
        if i is None: return
        if 0 <= i < len(items): apply(items[i][0]); return
        if i == len(items): page += 1; continue
        if not typed: return
        query, page, seed = typed, 1, None

if __name__ == "__main__":
    try: main()
    finally: busy.hide()
