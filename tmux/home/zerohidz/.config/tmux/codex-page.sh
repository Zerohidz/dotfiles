#!/usr/bin/env bash
# Send Codex a native half-page mouse scroll while preserving its navigation table.
set -eu
pane_id="${1:?pane id required}"
client_name="${2:?client name required}"
direction="${3:?direction required}"
script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
identity=$("$script_dir/ctrl-n.sh" "$pane_id" "$client_name" identity)
active_pane=$(tmux display-message -p -c "$client_name" '#{pane_id}')
if [[ -z "$identity" || "$active_pane" != "$pane_id" ]]; then
  tmux switch-client -c "$client_name" -T root
  exit 0
fi
case "$direction" in
  up) button=64 ;;
  down) button=65 ;;
  *) exit 1 ;;
esac
height=$(tmux display-message -p -t "$pane_id" '#{pane_height}')
width=$(tmux display-message -p -t "$pane_id" '#{pane_width}')
x=$((width / 2)); (( x < 1 )) && x=1
y=$((height / 3)); (( y < 2 )) && y=2
count=$(((height + 3) / 6)); (( count < 1 )) && count=1
wheel=$(printf '\033[<%s;%s;%sM' "$button" "$x" "$y")
for ((i = 0; i < count; i++)); do
  tmux send-keys -t "$pane_id" -l "$wheel"
done
tmux switch-client -c "$client_name" -T codex-nav
