#!/usr/bin/env bash
# tmux C-n: pane'de nvim/vim çalışıyorsa ona geçir, yoksa tam history dump aç.
pane_id="$1"
pane_tty=$(tmux display-message -p -t "$pane_id" '#{pane_tty}')

if ps -o state=,comm= -t "$pane_tty" 2>/dev/null \
    | grep -iqE '^[^TXZ ]+ +(\S+/)?g?(view|l?n?vim?x?)(diff)?$'; then
  tmux send-keys -t "$pane_id" C-n
else
  "$HOME/.config/tmux/dump-scrollback.sh" "$pane_id"
fi
