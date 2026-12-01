# Load completion after the first prompt, while the line editor is idle.
_dursun_init_completion() {
  [[ ${_dursun_completion_ready:-0} == 1 ]] && return 0
  autoload -Uz compinit
  compinit -i || return
  local nvm_completion="$NVM_DIR/bash_completion"
  if [[ ! -s "$nvm_completion" && -n ${HOMEBREW_PREFIX-} ]]; then
    nvm_completion="$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm"
  fi
  [[ -s "$nvm_completion" ]] && source "$nvm_completion"
  (( $+commands[fzf] )) && eval "$(fzf --zsh)"
  # Register cd completion now that compdef exists; cd itself was available immediately.
  (( $+commands[zoxide] )) && eval "$(zoxide init zsh --cmd cd)"
  typeset -g _dursun_completion_ready=1
}

if [[ -o zle && -t 0 && -t 1 && -r "$HOME/.config/zsh/vendor/zsh-defer/zsh-defer.plugin.zsh" ]]; then
  source "$HOME/.config/zsh/vendor/zsh-defer/zsh-defer.plugin.zsh"
  zsh-defer -dm -t 0.7 _dursun_init_completion
else
  # Scripts and non-TTY interactive shells cannot service deferred ZLE events.
  _dursun_init_completion
fi
