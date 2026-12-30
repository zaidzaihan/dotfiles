#!/usr/bin/python3 -I
"""Super+Shift+E: find a file or folder with wofi, then show it in Thunar.
Type a name (several words = all must match), press Enter, pick a result.
Folders open; files are selected inside their folder."""
import os, subprocess, sys
from pathlib import Path

HOME = Path.home()
ICONS = HOME / ".local/share/icons/WhiteSur-dark"
LIMIT = 150
# names of folders that are only clutter in search results (hidden ones are skipped anyway)
SKIP = ["node_modules", "__pycache__", "venv", "site-packages", "/Android/Sdk", "/develop/flutter", "/go/pkg"]

def wofi(prompt, lines, *extra):
    r = subprocess.run(["wofi", "--dmenu", "--prompt", prompt, "--cache-file", "/dev/null",
                        "-D", "allow_markup=false", *extra],
                       input="\n".join(lines), text=True, capture_output=True)
    return r.stdout.strip("\n")

def search(query):
    words = query.split()
    cmd = ["fd", "--ignore-case", "--fixed-strings", "--no-ignore", "--print0", "--base-directory", str(HOME)]
    for s in SKIP: cmd += ["--exclude", s]
    for w in words[1:]: cmd += ["--and=" + w]
    out = subprocess.run(cmd + ["--", words[0]], capture_output=True).stdout
    found = [os.fsdecode(p).removeprefix("./").rstrip("/") for p in out.split(b"\0") if p]
    q = query.lower()
    def rank(p):
        name = os.path.basename(p).lower()
        exact = 0 if q in (name, os.path.splitext(name)[0]) else 1 if name.startswith(q) else 2
        return (exact, p.count("/"), len(name), name)
    return sorted(found, key=rank)

def icon(p):
    if p.is_dir(): return ICONS / "places/scalable/folder.svg"
    ext = p.suffix.lower()
    kind = ("image-x-generic" if ext in (".png", ".jpg", ".jpeg", ".webp", ".gif", ".svg") else
            "video-x-generic" if ext in (".mp4", ".mkv", ".webm", ".mov") else
            "audio-x-generic" if ext in (".mp3", ".wav", ".flac", ".m4a", ".ogg") else
            "application-pdf" if ext == ".pdf" else "text-x-generic")
    return ICONS / f"mimes/scalable/{kind}.svg"

def row(rel):
    clean = lambda s: "".join(c if c.isprintable() else "?" for c in s).replace(":", "∶")
    p, parent = HOME / rel, os.path.dirname(rel)
    text = clean(f"{os.path.basename(rel)}   ~/{parent}" if parent else f"{rel}   ~")
    i = icon(p)
    return f"img:{i}:text:{text}" if i.exists() else text

def show(p):
    if p.is_dir():
        subprocess.Popen(["thunar", str(p)], start_new_session=True)
    else:
        subprocess.run(["gdbus", "call", "--session", "--dest", "org.freedesktop.FileManager1",
                        "--object-path", "/org/freedesktop/FileManager1",
                        "--method", "org.freedesktop.FileManager1.ShowItems", f"['{p.as_uri()}']", ""],
                       stdout=subprocess.DEVNULL)

def main():
    if subprocess.run(["pkill", "-x", "wofi"]).returncode == 0: return   # shortcut again = close
    query = " ".join(sys.argv[1:]) or wofi("Search files... | ファイル", [], "--height", "90")
    if not query.strip(): return
    found = search(query)
    if not found:
        subprocess.run(["notify-send", "-a", "File search", "-t", "2500", "Nothing found", query]); return
    count = f"{LIMIT} of {len(found)}" if len(found) > LIMIT else str(len(found))
    found = found[:LIMIT]
    pick = wofi(f"{count} found, type to narrow down", map(row, found), "--width", "820",
                "-D", "dmenu-print_line_num=true")
    if pick.isdigit() and int(pick) < len(found): show(HOME / found[int(pick)])

if __name__ == "__main__":
    main()
