function source --description 'Source Fish files, or reload personal .zshrc/.bashrc settings'
    if test (count $argv) -eq 1
        set -l targets "$HOME/.zshrc" "$HOME/.bashrc"
        set -q FISH_BRIDGE_RC; and set targets "$FISH_BRIDGE_RC"
        set -q FISH_ZSH_RC; and set -a targets "$FISH_ZSH_RC"
        set -l resolved (path resolve -- "$argv[1]")
        for target in $targets
            if test "$resolved" = (path resolve -- "$target")
                zsh-sync
                return $status
            end
        end
    end
    builtin source $argv
end
