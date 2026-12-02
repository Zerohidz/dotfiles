# Keep the installed default Node available without running NVM at startup.
# NVM's own install location first, then Homebrew (macOS), then the Arch package.
_dursun_nvm_sh=
for _dursun_candidate in "$NVM_DIR/nvm.sh" "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/nvm.sh" /usr/share/nvm/nvm.sh; do
  if [[ -s $_dursun_candidate ]]; then
    _dursun_nvm_sh=$_dursun_candidate
    break
  fi
done
unset _dursun_candidate
# Bridge command dispatch inherits Fish's current Node selection, including deactivate.
function nvm {
  unfunction nvm
  if [[ -n $_dursun_nvm_sh ]]; then
    source "$_dursun_nvm_sh" --no-use || return
    nvm "$@"
  else
    print -u2 -- "NVM is not installed"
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
  elif [[ -n $_dursun_nvm_sh ]]; then
    unfunction nvm
    source "$_dursun_nvm_sh"
  fi
}
_nvm_startup_default
unfunction _nvm_startup_default
