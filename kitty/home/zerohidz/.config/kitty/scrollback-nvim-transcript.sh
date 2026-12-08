#!/usr/bin/env bash
# stdin'den gelen Codex tam konusmasini nvim pager'da acar (kitty overlay).
if ! command -v nvim >/dev/null 2>&1 && [[ -x /opt/homebrew/bin/nvim ]]; then
  export PATH="/opt/homebrew/bin:$PATH"
fi
exec nvim - -c 'setfiletype markdown' -c 'source ~/.config/tmux/transcript-scrollback.vim'
