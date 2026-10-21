function __zsh_run --description 'Run a personal command with its original Zsh semantics'
    set -l script (command mktemp -t fish-zsh-run.XXXXXX)
    or return 1
    command /usr/bin/python3 "$HOME/.config/fish/helpers/zsh_bridge.py" run "$script" $argv
    source "$script"
    set -l result $status
    command rm -f -- "$script"
    return $result
end
