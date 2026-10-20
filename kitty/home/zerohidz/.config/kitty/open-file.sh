#!/bin/sh
# macOS GUI launches need the login-shell PATH; Linux keeps Kitty's PATH.
case "$(uname -s)" in
    Darwin) exec /bin/zsh -lic 'exec "$@"' kitty-open "$@" ;;
    *) exec "$@" ;;
esac
