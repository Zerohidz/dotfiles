    zsh-sync
    # Shell hooks use native Fish implementations.
    if command -q jenv
        # jenv completions invoke jenv before init defines its wrapper. Avoid the
        # Homebrew autoload wrapper, which runs rehash despite --no-rehash.
        function jenv
            command jenv $argv
        end
        command jenv init - --no-rehash fish | source
        if functions -q __jenv_export_hook
            __jenv_export_hook
        end
    end
    if command -q zoxide
        zoxide init fish --cmd cd | source
    end

builtin source "$HOME/.config/fish/helpers/java-prompt-cache.fish"
