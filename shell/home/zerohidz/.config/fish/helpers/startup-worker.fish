# Prepare shell state in a child; only the completed script reaches the parent.
set -l directory $argv[1]
command /usr/bin/python3 "$HOME/.config/fish/helpers/shell_bridge.py" startup "$directory/bridge.fish"
or exit 1
builtin source "$directory/bridge.fish"
or exit 1
set -l previous (functions --all --names)
if command -q jenv
    function jenv
        command jenv $argv
    end
    command jenv init - --no-rehash fish | builtin source
    or exit 1
    if functions -q __jenv_export_hook
        __jenv_export_hook
    end
end
builtin source "$HOME/.config/fish/helpers/java-prompt-cache.fish"
if command -q zoxide
    zoxide init fish --cmd cd | builtin source
end
begin
    command cat "$directory/bridge.fish" | string match -v 'return *'
    for variable in PATH JENV_SHELL JENV_LOADED JAVA_HOME JDK_HOME JENV_FORCEJAVAHOME JENV_FORCEJDKHOME __dursun_java_selection
        if set -q $variable
            set -l scope -gx
            string match -q '__dursun_*' -- $variable; and set scope -g
            printf 'set %s %s %s\n' $scope $variable (string join ' ' -- (string escape -- $$variable))
        else
            printf 'set -e %s\n' $variable
        end
    end
    # Preserve native event hooks and completions, without rerunning their setup.
    for name in (functions --all --names)
        if not contains -- $name $previous; or contains -- $name jenv cd cdi
            functions $name
        end
    end
    complete -c jenv
    complete -c cd
    complete -c cdi
    complete -c __zoxide_z
    printf 'set -g __dursun_startup_ready 1\n'
end > "$directory/ready.part"
command mv "$directory/ready.part" "$directory/ready.fish"
