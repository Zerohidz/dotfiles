# Karabiner sends Option+arrows in Kitty to avoid macOS Control+arrow shortcuts.
if status is-interactive
    bind alt-left end-selection prevd-or-backward-word
    bind alt-right end-selection nextd-or-forward-word
    bind alt-shift-left 'if not commandline --selection-start >/dev/null; commandline -f begin-selection; end; commandline -f backward-word'
    bind alt-shift-right 'if not commandline --selection-start >/dev/null; commandline -f begin-selection; end; commandline -f forward-word'
end
