function zsh-sync --description 'Reload personal exports, aliases and functions from .zshrc (macOS) or .bashrc'
    if set -q __dursun_startup_pid
        __dursun_ensure_startup
    end
    if not set -q __zsh_baseline
        set -g __zsh_baseline (command /usr/bin/python3 -c 'import os,json; print(json.dumps(dict(os.environ)))')
    end
    set -l script (command mktemp -t fish-zsh-sync.XXXXXX)
    or return 1
    printf '%s' "$__zsh_baseline" | command /usr/bin/python3 "$HOME/.config/fish/helpers/shell_bridge.py" sync "$script"
    source "$script"
    set -l result $status
    command rm -f -- "$script"
    return $result
end
