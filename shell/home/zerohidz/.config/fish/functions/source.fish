function source --description 'Source Fish files, or reload personal .zshrc settings'
    if test (count $argv) -eq 1
        set -l target "$HOME/.zshrc"
        if set -q FISH_ZSH_RC
            set target "$FISH_ZSH_RC"
        end
        if test (path resolve -- "$argv[1]") = (path resolve -- "$target")
            zsh-sync
            return $status
        end
    end
    builtin source $argv
end
