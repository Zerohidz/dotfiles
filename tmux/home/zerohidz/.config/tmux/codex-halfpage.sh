#!/usr/bin/env bash
# Codex wheel scroll: approximate half of current terminal viewport.
set -eu
pane_id="${1:?pane id required}"
client_name="${2:?client name required}"
direction="${3:?direction required}"
script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
if [[ -z "$("$script_dir/ctrl-n.sh" "$pane_id" "$client_name" identity)" ]]; then
  tmux switch-client -c "$client_name" -T root
  exit 0
fi
height=$(tmux display-message -p -t "$pane_id" '#{pane_height}')
[[ "$height" =~ ^[0-9]+$ ]] || exit 1
count=$(( (height + 3) / 6 ))
(( count > 0 )) || count=1
case "$direction" in
  up) wheel=$'\e[<64;1;1M' ;;
  down) wheel=$'\e[<65;1;1M' ;;
  *) exit 1 ;;
esac
bytes=""
for ((i=0; i<count; i++)); do bytes+="$wheel"; done
tmux send-keys -t "$pane_id" -l "$bytes"
tmux switch-client -c "$client_name" -T codex-nav
