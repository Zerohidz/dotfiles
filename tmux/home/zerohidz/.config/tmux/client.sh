#!/bin/sh
# Restore the outer terminal after an interactive tmux client exits. In
# particular, clear leaked alternate-screen/scroll-region state in :terminal.
restore=false
if [ -t 0 ] && [ -t 1 ] && [ -z "${TMUX-}" ]; then
    [ "$#" -eq 0 ] && restore=true
    for arg do
        case "$arg" in
            a|at|att|atta|attac|attach|attach-session|new|new-session) restore=true ;;
        esac
    done
    for arg do
        case "$arg" in
            -d|-C|-CC) restore=false ;;
        esac
    done
fi
if [ "$restore" = true ] && [ -n "${KITTY_WINDOW_ID:-}" ] && [ -z "${TMUX:-}" ]; then
    printf '\033]1337;SetUserVar=in_tmux=MQ==\007'
fi
tmux "$@"
result=$?
if [ "$restore" = true ]; then
    if [ -n "${KITTY_WINDOW_ID:-}" ] && [ -z "${TMUX:-}" ]; then
        printf '\033]1337;SetUserVar=in_tmux\007'
    fi
    # End synchronized output and alternate screen before a full terminal reset.
    printf '\033[?2026l\033[?1049l\033c'
fi
exit "$result"
