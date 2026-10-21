export EDITOR=nvim
export VISUAL=nvim

# Register every completion directory before initializing the completion system.
typeset -U fpath
[[ -d /opt/homebrew/share/zsh/site-functions ]] && fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
[[ -d "$HOME/.docker/completions" ]] && fpath=("$HOME/.docker/completions" $fpath)

export NVM_DIR="$HOME/.nvm"
source "$HOME/.config/zsh/nvm-lazy.zsh"

export PATH="$HOME/.jenv/bin:$PATH"
if [[ -z ${FISH_ZSH_BRIDGE-} ]]; then
  eval "$(jenv init - --no-rehash)"
fi

# Personal command scripts
export PATH="$HOME/scripts:$PATH"
export PATH="/opt/homebrew/opt/curl/bin:$PATH"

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

function y() {
	local tmp cwd; tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
	command yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd" || builtin true
	command rm -f -- "$tmp"
}

# Başlıklı, ikonlu ve renkli dosya listesi
alias n='neovide --fork'
unfunction nt 2>/dev/null
alias nt='nvim'
alias codex='codex --yolo'
alias t='tmux attach'
function tmux() {
  if [[ -r "$HOME/.config/tmux/client.sh" ]]; then
    /bin/sh "$HOME/.config/tmux/client.sh" "$@"
  else
    command tmux "$@"
  fi
}
alias ls='eza --long --header --icons=always --color=always --group-directories-first --time-style="+%d %b %H:%M"'
alias d='ddgr'
unalias wiki 2>/dev/null
unfunction wiki 2>/dev/null
unalias w 2>/dev/null
function w {
  command wikit "$@" -l tr --link
}

# Personal terminal prompt (Caskaydia Mono Nerd Font).
if [[ -z ${FISH_ZSH_BRIDGE-} && -r "$HOME/.config/zsh/prompt.zsh" ]]; then
  source "$HOME/.config/zsh/prompt.zsh"
fi

# Remember frequently visited directories; allow partial names with cd.
if [[ -z ${FISH_ZSH_BRIDGE-} ]] && (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh --cmd cd)"
fi

# Preferred terminal for tools that honor $TERMINAL.
export TERMINAL=kitty

# Deferred completion: keep the first prompt responsive.
if [[ -z ${FISH_ZSH_BRIDGE-} ]]; then
  source "$HOME/.config/zsh/completion-init.zsh"
fi

# Search the web in Chawan.
alias c='opencode'

function b {
  command cha "ddg:$*"
}

function bb {
  command cha "br:$*"
}

function bg {
  local query
  query=$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote_plus(sys.argv[1]))' "$*") || return
  command cha "https://www.google.com/search?q=$query"
}
