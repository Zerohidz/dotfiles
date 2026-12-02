function nvm --description 'Run NVM in Bash and synchronize the Node environment'
    set -l state (command mktemp -t fish-nvm.XXXXXX)
    or return 1
    command /bin/bash -c '
        state=$1
        shift
        export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
        nvm_script=
        for candidate in "$NVM_DIR/nvm.sh" "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/nvm.sh" /usr/share/nvm/nvm.sh; do
            if [[ -s "$candidate" ]]; then
                nvm_script="$candidate"
                break
            fi
        done
        if [[ ! -s "$nvm_script" ]]; then
            printf "NVM is not installed: %s\n" "$nvm_script" >&2
            exit 127
        fi
        . "$nvm_script" --no-use || exit $?
        nvm "$@"
        result=$?
        printf "%s\0%s\0%s\0" "$PATH" "${NVM_BIN-}" "${NVM_INC-}" > "$state"
        exit "$result"
    ' fish-nvm "$state" $argv
    set -l result $status
    set -l fields (string split0 < "$state")
    command rm -f -- "$state"
    if test (count $fields) -eq 3
        set -gx PATH (string split : -- "$fields[1]")
        if test -n "$fields[2]"
            set -gx NVM_BIN "$fields[2]"
        else
            set -e NVM_BIN
        end
        if test -n "$fields[3]"
            set -gx NVM_INC "$fields[3]"
        else
            set -e NVM_INC
        end
    end
    return $result
end
