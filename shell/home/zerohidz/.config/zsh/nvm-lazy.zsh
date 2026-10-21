# Keep the installed default Node available without running NVM at startup.
# Bridge command dispatch inherits Fish's current Node selection, including deactivate.
function nvm {
  unfunction nvm
  if [[ -s /opt/homebrew/opt/nvm/nvm.sh ]]; then
    source /opt/homebrew/opt/nvm/nvm.sh --no-use || return
    nvm "$@"
  else
    print -u2 -- "NVM is not installed: /opt/homebrew/opt/nvm/nvm.sh"
    return 127
  fi
}
function _nvm_startup_default {
  [[ ${FISH_ZSH_BRIDGE-} == run ]] && return
  # Nested shells keep an active selection inherited from nvm use. Sync still
  # rebuilds the configured default from its baseline environment.
  if [[ ${FISH_ZSH_BRIDGE-} != sync && -n ${NVM_BIN-} &&
        $NVM_BIN == "$NVM_DIR"/versions/node/*/bin &&
        -x "$NVM_BIN/node" && $(command -v node) == "$NVM_BIN/node" ]]; then
    return
  fi
  local version=default target depth=0
  # Resolve simple aliases using builtins; complex aliases retain NVM's resolver.
  while [[ -r "$NVM_DIR/alias/$version" && $depth -lt 20 ]]; do
    IFS= read -r target < "$NVM_DIR/alias/$version" || [[ -n $target ]] || break
    version=$target
    (( depth++ ))
  done
  version=${version#v}
  if [[ $version == <->.<->.<-> && -x "$NVM_DIR/versions/node/v$version/bin/node" ]]; then
    export NVM_BIN="$NVM_DIR/versions/node/v$version/bin"
    export NVM_INC="$NVM_DIR/versions/node/v$version/include/node"
    # Remove previous NVM selections before adding the configured default.
    local entry
    local -a kept
    for entry in $path; do
      [[ $entry == "$NVM_DIR"/versions/node/*/bin || $entry == "$NVM_DIR"/bin ]] || kept+=("$entry")
    done
    path=("$NVM_BIN" "${kept[@]}")
    export PATH
  elif [[ -s /opt/homebrew/opt/nvm/nvm.sh ]]; then
    unfunction nvm
    source /opt/homebrew/opt/nvm/nvm.sh
  fi
}
_nvm_startup_default
unfunction _nvm_startup_default
