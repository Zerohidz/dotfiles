# Keep PATH setup small; integration setup runs outside the editor.
if test (uname -s) = Darwin
    set -l brew_prefix /opt/homebrew
    if not test -x "$brew_prefix/bin/brew"
        set brew_prefix /usr/local
    end
    if test -x "$brew_prefix/bin/brew"
        set -gx HOMEBREW_PREFIX "$brew_prefix"
        set -gx HOMEBREW_CELLAR "$brew_prefix/Cellar"
        set -gx HOMEBREW_REPOSITORY "$brew_prefix"
        if test "$brew_prefix" = /usr/local
            set -gx HOMEBREW_REPOSITORY "$brew_prefix/Homebrew"
        end
        fish_add_path --global --move --path "$brew_prefix/bin" "$brew_prefix/sbin"
        if test -n "$MANPATH"
            set -gx MANPATH (string replace --regex '^:*(.*?):*$' ':$1' -- "$MANPATH")
        end
        if not set -q INFOPATH
            set INFOPATH ''
        end
        set -gx INFOPATH "$brew_prefix/share/info" $INFOPATH
    end
end
if status is-interactive
    set -g fish_greeting
    # Ctrl+N outside tmux/Neovim: open Kitty's scrollback in the Neovim pager.
    # kitty.conf passes Ctrl+N through as \x0e; tmux and Neovim handle their own.
    if set -q KITTY_WINDOW_ID; and not set -q TMUX
        function __dursun_kitty_scrollback
            command kitten @ action pipe @screen_scrollback overlay "$HOME/.config/kitty/scrollback-nvim.sh"
        end
        bind ctrl-n __dursun_kitty_scrollback
    end
    if isatty stdin; and isatty stdout
        source "$HOME/.config/fish/functions/__dursun_startup.fish"
        __dursun_startup
    else
        source "$HOME/.config/fish/helpers/startup-sync.fish"
        set -g __dursun_startup_ready 1
    end
end
