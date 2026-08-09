#!/usr/bin/env bash
f="$1"
nvim "$f" -c 'set filetype=scrollback' -c 'source ~/.config/nvim/scrollback.vim'
rm -f "$f"
