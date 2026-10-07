#!/usr/bin/env bash
# tmux C-n: pane'de nvim/vim çalışıyorsa ona geçir; claude çalışıyorsa claude-nav
# key table'ına gir (Neovide'daki terminal normal mod karşılığı); yoksa tam history dump aç.
pane_id="$1"
pane_tty=$(tmux display-message -p -t "$pane_id" '#{pane_tty}')
procs=$(ps -o state=,comm=,args= -t "$pane_tty" 2>/dev/null | grep -vE '^[TXZ]')

if grep -iqE '^\S+ +(\S+/)?g?(view|l?n?vim?x?)(diff)?( |$)' <<<"$procs"; then
  tmux send-keys -t "$pane_id" C-n
elif grep -qE '(^|[ /])claude( |$)' <<<"$procs"; then
  tmux switch-client -T claude-nav
else
  "$HOME/.config/tmux/dump-scrollback.sh" "$pane_id"
fi
