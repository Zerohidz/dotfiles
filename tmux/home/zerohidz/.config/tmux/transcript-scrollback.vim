" Codex tam konusmasi goruntuleyici (acik kaynak: codex-transcript.py).
nnoremap <buffer> q <cmd>q!<cr>

set nonumber
set norelativenumber
set signcolumn=no
set nowrap
set foldmethod=manual

" Son ajan yanitina atla; oradan k/CTRL-U ile yukari taranir.
call cursor(line('$'), 0)
silent! call search('^\*\*Ajan', 'bW')
silent! normal! zz

autocmd! InsertEnter,InsertLeave
