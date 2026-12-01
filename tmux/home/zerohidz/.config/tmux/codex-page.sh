#!/usr/bin/env bash
# Send Codex a native full-page key while preserving its navigation table.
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
  up) key=PageUp ;;
  down) key=PageDown ;;
  *) exit 1 ;;
esac
tmux send-keys -t "$pane_id" "$key"
tmux switch-client -c "$client_name" -T codex-nav
