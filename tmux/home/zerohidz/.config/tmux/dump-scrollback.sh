#!/usr/bin/env bash
# tmux C-n: pane'in tam history'sini nvim pager'da aç.
set -euo pipefail
f=$(mktemp /tmp/tmux-scrollback-XXXXXX.txt)
tmux capture-pane -pt "$1" -S - -E - > "$f"
tmux display-popup -B -w 100% -h 100% -E "$HOME/.config/tmux/open-scrollback.sh '$f'"
