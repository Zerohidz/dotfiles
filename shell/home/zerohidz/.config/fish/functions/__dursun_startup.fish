function __dursun_startup
    set -g __dursun_startup_dir (command mktemp -d -t fish-startup.XXXXXX)
    or return 1
    # The worker runs on the same Fish binary (Homebrew on macOS, /usr/bin on Linux).
    set -l fish_bin (status fish-path)
    command $fish_bin --no-config "$HOME/.config/fish/helpers/startup-worker.fish" "$__dursun_startup_dir" > /dev/null 2> "$__dursun_startup_dir/errors" &
    set -g __dursun_startup_pid $last_pid
    function __dursun_startup_finished --on-process-exit $__dursun_startup_pid
        __dursun_apply_startup
    end
    function __dursun_before_command --on-event fish_preexec
        __dursun_ensure_startup
    end
    function __dursun_startup_exit --on-event fish_exit
        if set -q __dursun_startup_pid
            command kill $__dursun_startup_pid 2>/dev/null
            wait $__dursun_startup_pid 2>/dev/null
        end
        if set -q __dursun_git_pid
            command kill $__dursun_git_pid 2>/dev/null
            wait $__dursun_git_pid 2>/dev/null
        end
        if set -q __dursun_startup_dir
            command rm -rf -- "$__dursun_startup_dir"
        end
    end
end

function __dursun_apply_startup
    set -q __dursun_startup_ready; and return 0
    test -f "$__dursun_startup_dir/ready.fish"; or return 1
    builtin source "$__dursun_startup_dir/ready.fish"
    set -l result $status
    set -e __dursun_startup_pid
    functions -e __dursun_startup_finished __dursun_before_command
    return $result
end

function __dursun_ensure_startup
    set -q __dursun_startup_ready; and return 0
    if set -q __dursun_startup_pid
        wait $__dursun_startup_pid 2>/dev/null
    end
    __dursun_apply_startup
    or begin
        # An unavailable worker must not leave personal commands missing.
        functions -e __dursun_before_command __dursun_startup_finished
        set -e __dursun_startup_pid
        builtin source "$HOME/.config/fish/helpers/startup-sync.fish"
        set -g __dursun_startup_ready 1
    end
end
