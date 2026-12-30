#!/bin/bash
# Super+C: show / hide a full-size Claude terminal (special workspace "claude").
# First press starts a new session; after that it stays running while hidden.
# Close it by quitting Claude; the next press starts it again.
exec 9>"$XDG_RUNTIME_DIR/claude-scratch.lock"
flock -n 9 || exit 0                       # still opening: ignore extra presses

there() { hyprctl clients -j | jq -e 'any(.[]; .class == "claude-scratch")' >/dev/null; }

if there; then
    hyprctl dispatch 'hl.dsp.workspace.toggle_special("claude")' >/dev/null
else
    # through zsh so Claude gets the same PATH as in a normal terminal
    setsid -f kitty --class claude-scratch --directory "$HOME" \
        zsh -ic 'exec claude --dangerously-skip-permissions' >/dev/null 2>&1 9>&-
    for _ in {1..50}; do there && break; sleep 0.1; done
fi
