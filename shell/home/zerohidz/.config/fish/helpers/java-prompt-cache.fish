# Keep the native export hook, but only query jenv when its selection changes.
function __dursun_java_selection
    set -l directory "$PWD"
    set -q JENV_DIR; and set directory "$JENV_DIR"
    printf '%s\n' "$directory" "$JENV_VERSION" "$JENV_ROOT"
    while test -n "$directory"
        if test -f "$directory/.java-version"
            string collect < "$directory/.java-version"
            break
        end
        test "$directory" = /; and break
        set directory (path dirname -- "$directory")
    end
    set -l root "$HOME/.jenv"
    set -q JENV_ROOT; and set root "$JENV_ROOT"
    test -f "$root/version"; and string collect < "$root/version"
end
if functions -q __jenv_export_hook
    functions -c __jenv_export_hook __dursun_native_java_export
    function __jenv_export_hook --on-event fish_prompt
        set -l selection (__dursun_java_selection | string collect)
        if test "$selection" != "$__dursun_java_selection"
            __dursun_native_java_export
            set -g __dursun_java_selection "$selection"
        end
    end
    set -g __dursun_java_selection (__dursun_java_selection | string collect)
end
