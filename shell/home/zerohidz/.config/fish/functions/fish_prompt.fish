function fish_prompt
    set -l last_status $status
    set -l branch
    printf '\n'
    if set -q SSH_CONNECTION
        set_color brblack
        printf '%s@%s ' "$USER" (prompt_hostname)
    end
    set_color --bold cyan
    set -l display_path (string replace -- "$HOME" '~' "$PWD")
    set -l segments (string split / -- "$display_path")
    if test (count $segments) -gt 2
        set display_path (string join / -- $segments[-2..-1])
    end
    printf ' %s' "$display_path"
    set_color normal
    __dursun_git_prompt
    if test -n "$__dursun_git_branch"
        set_color magenta
        printf '  %s' "$__dursun_git_branch"
        if test "$__dursun_git_dirty" = 1
            set_color yellow
            printf ' ●'
        end
    end
    printf '\n'
    if test "$last_status" -eq 0
        set_color green
        printf '❯ '
    else
        set_color red
        printf '❯ '
    end
    set_color normal
end
