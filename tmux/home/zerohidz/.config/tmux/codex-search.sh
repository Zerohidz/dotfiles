#!/usr/bin/env bash
# Search state belongs to one client, pane and live Codex process incarnation.
set -u
pane_id="${1:?pane id required}"
client_name="${2:?client name required}"
action="${3:?action required}"
script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
# Global options are per-server; checksum keeps arbitrary client names out of keys.
client_key=$(printf '%s' "$client_name" | cksum | awk '{print $1}')
state_key="@codex-search-$client_key"
identity=$("$script_dir/ctrl-n.sh" "$pane_id" "$client_name" identity)
active_pane=$(tmux display-message -p -c "$client_name" '#{pane_id}')
reset() {
  tmux set-option -gu "$state_key"
  tmux switch-client -c "$client_name" -T root
}
if [[ "$action" == open ]]; then
  if [[ -z "$identity" || "$active_pane" != "$pane_id" ]]; then reset; exit 0; fi
  tmux set-option -g "$state_key" "$client_name|$pane_id|$identity"
  tmux send-keys -t "$pane_id" F3
  tmux switch-client -c "$client_name" -T codex-search-input
  exit 0
fi
stored=$(tmux show-option -gqv "$state_key")
if [[ -z "$identity" || "$active_pane" != "$pane_id" || "$stored" != "$client_name|$pane_id|$identity" ]]; then
  # In particular never synthesize Enter into a replacement shell/process.
  reset
  exit 0
fi
case "$action" in
  accept|nav) tmux switch-client -c "$client_name" -T codex-search-nav ;;
  next) tmux send-keys -t "$pane_id" Enter; tmux switch-client -c "$client_name" -T codex-search-nav ;;
  previous) tmux send-keys -t "$pane_id" C-p; tmux switch-client -c "$client_name" -T codex-search-nav ;;
  edit) tmux switch-client -c "$client_name" -T codex-search-input ;;
  close) tmux send-keys -t "$pane_id" Escape; reset ;;
esac
