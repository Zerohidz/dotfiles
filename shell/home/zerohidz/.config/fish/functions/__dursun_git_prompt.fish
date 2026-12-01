function __dursun_git_prompt
    # Non-TTY scripts have no editor to repaint; preserve their prompt behavior.
    if not isatty stdin; or not isatty stdout
        set -g __dursun_git_branch (command git symbolic-ref --quiet --short HEAD 2>/dev/null)
        or set -g __dursun_git_branch (command git rev-parse --short HEAD 2>/dev/null)
        set -g __dursun_git_dirty 0
        if test -n "$__dursun_git_branch"
            set -l changes (GIT_OPTIONAL_LOCKS=0 command git status --porcelain --untracked-files=normal 2>/dev/null | string collect)
            test -n "$changes"; and set -g __dursun_git_dirty 1
        end
        return
    end
    set -q __dursun_startup_dir; or return
    set -l key "$PWD:$__dursun_git_generation"
    if test "$key" = "$__dursun_git_key"
        return
    end
    set -q __dursun_git_pid; and return
    set -g __dursun_git_key $key
    set -g __dursun_git_branch ''
    set -g __dursun_git_dirty 0
    # The worker runs on the same Fish binary (Homebrew on macOS, /usr/bin on Linux).
    set -l fish_bin (status fish-path)
    command $fish_bin --no-config "$HOME/.config/fish/helpers/git-worker.fish" "$__dursun_startup_dir/git.fish" >/dev/null 2>/dev/null &
    set -g __dursun_git_pid $last_pid
    function __dursun_git_finished --on-process-exit $__dursun_git_pid --inherit-variable key
        set -e __dursun_git_pid
        if test "$key" = "$PWD:$__dursun_git_generation"; and test -f "$__dursun_startup_dir/git.fish"
            builtin source "$__dursun_startup_dir/git.fish"
        else
            set -e __dursun_git_key
        end
        functions -e __dursun_git_finished
        commandline --function repaint 2>/dev/null
    end
end

function __dursun_git_invalidate --on-event fish_postexec
    set -g __dursun_git_generation (math "1 + 0$__dursun_git_generation")
end
