# Minimal PATH setup is builtin-only; integration setup runs outside the editor.
if test -d /opt/homebrew/bin
    set -gx HOMEBREW_PREFIX /opt/homebrew
    set -gx HOMEBREW_CELLAR /opt/homebrew/Cellar
    set -gx HOMEBREW_REPOSITORY /opt/homebrew
    fish_add_path --global --move --path /opt/homebrew/bin /opt/homebrew/sbin
    if test -n "$MANPATH"
        set -gx MANPATH (string replace --regex '^:*(.*?):*$' ':$1' -- "$MANPATH")
    end
    if not set -q INFOPATH
        set INFOPATH ''
    end
    set -gx INFOPATH /opt/homebrew/share/info $INFOPATH
end
if status is-interactive
    if isatty stdin; and isatty stdout
        source "$HOME/.config/fish/functions/__dursun_startup.fish"
        __dursun_startup
    else
        source "$HOME/.config/fish/helpers/startup-sync.fish"
        set -g __dursun_startup_ready 1
    end
end
