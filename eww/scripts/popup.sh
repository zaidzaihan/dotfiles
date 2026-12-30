#!/bin/bash
# Centered eww popups (tasks, cheat sheet). One open at a time; while open,
# Hyprland's "popup" submap makes Esc close it.
#   popup.sh toggle <todo-popup|cheatsheet>     popup.sh close
POPUPS="todo-popup cheatsheet"
D="$(dirname "$0")"

close_all() {
    for p in $POPUPS; do eww close "$p" >/dev/null 2>&1; done
    hyprctl dispatch 'hl.dsp.submap("reset")' >/dev/null
}

case "$1" in
  toggle)
    if eww active-windows | grep -q "^$2:"; then close_all; exit 0; fi
    close_all
    case "$2" in
      todo-popup) eww update todos="$("$D/todo.sh" list)" ;;
      cheatsheet) eww update cheats="$("$D/cheatsheet.sh")" ;;
    esac
    eww open "$2" && hyprctl dispatch 'hl.dsp.submap("popup")' >/dev/null ;;
  close) close_all ;;
esac
