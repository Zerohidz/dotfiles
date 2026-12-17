#!/usr/bin/env bash
exec nvim - -c 'lua dofile(vim.fn.expand("~/.config/kitty/scrollback-colors.lua"))' -c 'source ~/.config/nvim/scrollback.vim' -c 'nnoremap <buffer> q <cmd>qa!<cr>'
