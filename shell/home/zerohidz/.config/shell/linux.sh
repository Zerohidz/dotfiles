# Linux'a özel kişisel ayarlar: ~/.bashrc okur (Omarchy'nin varsayılanlarından sonra, commands.sh'tan önce).
# Fish bunları ~/.bashrc üzerinden köprüyle alır. Mac karşılığı ~/.zshrc'de.

# Linux'ta nvim Neovide penceresinde açılır; terminal nvim için nt (commands.sh).
alias nvim="neovide --fork"
alias claude="claude --dangerously-skip-permissions --chrome"

export PATH="$HOME/Scripts:$PATH"
export PATH="$PATH:$HOME/.dotnet/tools"
# uv kurulumunun PATH dosyası (~/.local/bin)
[[ -r "$HOME/.local/bin/env" ]] && . "$HOME/.local/bin/env"
export OPENCODE_DISABLE_CLAUDE_CODE=1 # opencode ~/.claude (CLAUDE.md, skills) okumasın

# tmux/nvim yokken C-n: kitty'nin scrollback pager'ını aç (tmux/nvim kendi
# C-n'ini zaten kendi seviyesinde yakalıyor, buraya hiç düşmüyor)
if [[ -n "${BASH_VERSION-}" && -n "${KITTY_WINDOW_ID-}" && -z "${TMUX-}" ]]; then
  kitty_scrollback_pager() {
    kitten @ action pipe "@screen_scrollback" "overlay" "$HOME/.config/kitty/scrollback-nvim.sh"
  }
  bind -x '"\C-n": kitty_scrollback_pager'
fi
