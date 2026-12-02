# Personal commands shared by every machine: sourced by ~/.zshrc (macOS) and ~/.bashrc (Linux).
# Fish gets them through helpers/shell_bridge.py. Keep this file valid in both Bash and Zsh.

export PATH="$HOME/scripts:$PATH"
# Preferred terminal for tools that honor $TERMINAL.
export TERMINAL=kitty

# Clear earlier definitions (Omarchy's aliases, old functions) so these win in both shells.
for _dursun_name in y nt w wiki t ls d c b bb bg tmux codex n; do
  unalias "$_dursun_name" 2>/dev/null
  unset -f "$_dursun_name" 2>/dev/null
done
unset _dursun_name

function y() {
	local tmp cwd yazi_bin=yazi
	if ! command -v yazi >/dev/null 2>&1 && [[ -n ${HOMEBREW_PREFIX-} && -x "$HOMEBREW_PREFIX/opt/yazi/bin/yazi" ]]; then
		yazi_bin="$HOMEBREW_PREFIX/opt/yazi/bin/yazi"
	fi
	tmp="$(mktemp -t "yazi-cwd.XXXXXX")" || return
	command "$yazi_bin" "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd" || builtin true
	command rm -f -- "$tmp"
}

alias n='neovide --fork'
# "command" skips any nvim alias (on Linux nvim opens Neovide).
alias nt='command nvim'
alias codex='codex --yolo'
alias t='tmux attach'
function tmux() {
  if [[ -r "$HOME/.config/tmux/client.sh" ]]; then
    /bin/sh "$HOME/.config/tmux/client.sh" "$@"
  else
    command tmux "$@"
  fi
}
# Başlıklı, ikonlu ve renkli dosya listesi
alias ls='eza --long --header --icons=always --color=always --group-directories-first --time-style="+%d %b %H:%M"'
alias d='ddgr'
function w {
  command wikit "$@" -l tr --link
}

alias c='opencode'

# Search the web in Chawan.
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
