#!/usr/bin/env bash
# Codex tam konusmasini tarayip nvim pager'da acar.
# Kullanim: open-transcript.sh --pane %pane_id   (tmux icinde, popup)
#           open-transcript.sh --shell-pid PID | --pid PID | --thread-id ID
# tmux disinda dogrudan gectigimiz tty'de nvim calistirir.
set -eu
script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
transcript_dir=$(mktemp -d -t codex-transcript.XXXXXX)
trap 'rm -rf -- "$transcript_dir"' EXIT
out="$transcript_dir/transcript.md"
python3 "$script_dir/codex-transcript.py" --out "$out" "$@"
if [[ -n "${TMUX:-}" ]]; then
  tmux display-popup -B -w 100% -h 100% -E \
    nvim "$out" -c 'set filetype=markdown' -c 'source ~/.config/tmux/transcript-scrollback.vim'
else
  nvim "$out" -c 'set filetype=markdown' -c 'source ~/.config/tmux/transcript-scrollback.vim'
fi
