#!/bin/bash
# Tasks backed by an Obsidian note (plain Markdown checkboxes).
# A description is an indented line under the task:
#   - [ ] Write report
#       intro + charts, send to Dr. Lim
#
#   todo.sh list          -> JSON for eww
#   todo.sh toggle LINE   -> tick/untick the task on that line
#   todo.sh add           -> rofi prompts: task, then optional details
#   todo.sh clear         -> remove finished tasks (and their details)
#   todo.sh open          -> open the note (Obsidian if installed)
#   todo.sh popup         -> show/hide the full task panel
FILE="${TODO_FILE:-$HOME/Documents/Notes/Todo.md}"
MAX=7
[ -f "$FILE" ] || { mkdir -p "$(dirname "$FILE")"; printf '# Todo\n\n' > "$FILE"; }

refresh() { eww update todos="$("$0" list)" >/dev/null 2>&1; }

prompt() {  # prompt "Label" "message (optional)"
    local theme='mainbox { children: [ inputbar ]; } window { width: 560px; }'
    [ -n "$2" ] && theme='mainbox { children: [ message, inputbar ]; } window { width: 560px; }'
    rofi -dmenu -p "$1" ${2:+-mesg "$2"} -theme-str "$theme" </dev/null
}

case "$1" in
  list|clear)
    python3 -I - "$1" "$FILE" "$MAX" <<'PY'
import sys, re, json
mode, path, mx = sys.argv[1], sys.argv[2], int(sys.argv[3])
lines = open(path, encoding='utf-8').read().split('\n')
task = re.compile(r'^(\s*)[-*] \[( |x|X)\] (.*)$')
tasks, i = [], 0
while i < len(lines):
    m = task.match(lines[i])
    if not m:
        i += 1; continue
    ind = len(m.group(1).expandtabs(4))
    j, desc = i + 1, []
    # description = following lines indented deeper than the task, that aren't tasks
    while j < len(lines) and lines[j].strip() and not task.match(lines[j]) \
          and len(lines[j]) - len(lines[j].lstrip()) > ind:
        desc.append(lines[j].strip()); j += 1
    tasks.append({"line": i + 1, "end": j, "done": m.group(2) in 'xX',
                  "text": re.sub(r'\s+', ' ', m.group(3)).strip(), "desc": ' '.join(desc)})
    i = j
if mode == 'clear':
    drop = set()
    for t in tasks:
        if t["done"]: drop.update(range(t["line"] - 1, t["end"]))
    open(path, 'w', encoding='utf-8').write('\n'.join(l for k, l in enumerate(lines) if k not in drop))
    sys.exit()
for t in tasks: t.pop("end")
op = [t for t in tasks if not t["done"]]; dn = [t for t in tasks if t["done"]]
print(json.dumps({"items": (op + dn)[:mx], "all": op + dn, "open": len(op), "done": len(dn)}))
PY
    if [ "$1" = clear ]; then refresh; fi ;;
  toggle)
    n="$2"; [[ "$n" =~ ^[0-9]+$ ]] || exit 1
    sed -i -E "${n}{s/^(\s*[-*]) \[ \]/\1 [x]/;t;s/^(\s*[-*]) \[[xX]\]/\1 [ ]/}" "$FILE"
    refresh ;;
  add)
    pkill -x rofi && exit 0
    t=$(prompt "New task" | tr -d '\n' | sed 's/^\s*//;s/\s*$//')
    [ -n "$t" ] || exit 0
    d=$(prompt "Details" "<b>$(printf '%s' "$t" | sed 's/&/\&amp;/g;s/</\&lt;/g')</b>   ·   optional, Enter to skip" | tr -d '\n' | sed 's/^\s*//;s/\s*$//')
    [ -n "$(tail -c1 "$FILE")" ] && echo >> "$FILE"
    printf -- '- [ ] %s\n' "$t" >> "$FILE"
    [ -n "$d" ] && printf '    %s\n' "$d" >> "$FILE"
    notify-send -a Tasks -t 1800 "Added to Tasks" "$t${d:+
$d}"
    refresh ;;
  open)
    "$(dirname "$0")/popup.sh" close
    if command -v obsidian >/dev/null; then
      xdg-open "obsidian://open?path=$(python3 -I -c 'import sys,urllib.parse;print(urllib.parse.quote(sys.argv[1]))' "$FILE")"
    else
      kitty -e "${EDITOR:-nano}" "$FILE" &
    fi ;;
  popup)       exec "$(dirname "$0")/popup.sh" toggle todo-popup ;;
  popup-close) exec "$(dirname "$0")/popup.sh" close ;;
esac
