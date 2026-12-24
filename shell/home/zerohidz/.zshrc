export EDITOR=nvim
export VISUAL=nvim

# Register every completion directory before initializing the completion system.
typeset -U fpath
if [[ $OSTYPE == darwin* ]]; then
  if [[ -x /opt/homebrew/bin/brew ]]; then
    export HOMEBREW_PREFIX=/opt/homebrew
  elif [[ -x /usr/local/bin/brew ]]; then
    export HOMEBREW_PREFIX=/usr/local
  fi
  if [[ -n ${HOMEBREW_PREFIX-} ]]; then
    [[ -d "$HOMEBREW_PREFIX/share/zsh/site-functions" ]] && fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" $fpath)
    [[ -d "$HOMEBREW_PREFIX/opt/curl/bin" ]] && path=("$HOMEBREW_PREFIX/opt/curl/bin" $path)
  fi
fi
[[ -d "$HOME/.docker/completions" ]] && fpath=("$HOME/.docker/completions" $fpath)

export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
source "$HOME/.config/zsh/nvm-lazy.zsh"

export PATH="$HOME/.jenv/bin:$PATH"
if [[ -z ${FISH_ZSH_BRIDGE-} ]] && (( $+commands[jenv] )); then
  eval "$(jenv init - --no-rehash)"
fi

[[ -d "$HOME/.cargo/bin" ]] && path=("$HOME/.cargo/bin" $path)

if [[ -z ${FISH_ZSH_BRIDGE-} ]]; then
# Search history using the text before the cursor; empty input browses all history.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
for keymap in emacs viins; do
  bindkey -M "$keymap" '^[[A' up-line-or-beginning-search
  bindkey -M "$keymap" '^[OA' up-line-or-beginning-search
  bindkey -M "$keymap" '^[[B' down-line-or-beginning-search
  bindkey -M "$keymap" '^[OB' down-line-or-beginning-search
done
unset keymap

# Tab completion: selectable menu, case-insensitive fallback, descriptions.
zmodload zsh/complist
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list '' 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*:descriptions' format '%B%d%b'

# Keep a larger history and save commands as they are entered.
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_DUPS HIST_REDUCE_BLANKS INC_APPEND_HISTORY

fi

# Commands shared with Linux (Bash) live in one file.
source "$HOME/.config/shell/commands.sh"

# Preserve the macOS command shortcuts and the default Codex permission prompts.
unalias codex 2>/dev/null
alias c='codex'
alias oc='opencode'
alias ff='fzf'
alias agy='agy --dangerously-skip-permissions'

function wi {
  command wikit "$@" --link
}

# Personal terminal prompt (Caskaydia Mono Nerd Font).
if [[ -z ${FISH_ZSH_BRIDGE-} && -r "$HOME/.config/zsh/prompt.zsh" ]]; then
  source "$HOME/.config/zsh/prompt.zsh"
fi

# Remember frequently visited directories; allow partial names with cd.
if [[ -z ${FISH_ZSH_BRIDGE-} ]] && (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh --cmd cd)"
fi

# Deferred completion: keep the first prompt responsive.
if [[ -z ${FISH_ZSH_BRIDGE-} ]]; then
  source "$HOME/.config/zsh/completion-init.zsh"
fi
