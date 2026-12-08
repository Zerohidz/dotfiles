#!/usr/bin/env bash
# Kitty Ctrl+N: codex tam konusmasini nvim'de acar; kabuk icinde tmux
# davranisini oldugu gibi tmux'a birakir. tmux'tan kovulmus (killed) bir
# kabukta ic tmux sunucusu uzerinden dogrudan popup acar.
# ciktisiz/hatali: orijinal kitty scrollback eslemesi calisir.
# Hata ayiklama: /tmp/codex-ctrl-n.log
set -u
if ! command -v tmux >/dev/null 2>&1 && [[ -x /opt/homebrew/bin/tmux ]]; then
  export PATH="/opt/homebrew/bin:$PATH"
fi
log() { printf '%s %s\n' "$(date +%T)" "$*" >>/tmp/codex-ctrl-n.log; }
me=$(ps -o pgid=,ppid= -p $$ 2>/dev/null) || exit 1
pgid=$(echo "$me" | awk '{print $1}')
ppid=$(echo "$me" | awk '{print $2}')
pp_comm=$(ps -p "$ppid" -o comm= 2>/dev/null)
pp_leader=$(ps -o pgid= -p "$ppid" 2>/dev/null | tr -d ' ')

# Kabugun ONDEKI isini bul: kabuk liderse kendisi, degilse pgid==own-pid olan
# cocugu (foreground process group lideri). Arka plan isleri atlanir.
fg_leader() {
  local sh=$1 rows l
  if [[ "$(ps -o pgid= -p "$sh" | tr -d ' ')" == "$sh" ]]; then
    echo "$sh"; return 0
  fi
  rows=$(ps -axo pid=,pgid=,ppid= | awk -v s="$sh" '$3==s && $1==$2 {print $1}')
  for l in $rows; do echo "$l"; return 0; done
  return 1
}

open_outer() {
  local pane
  for pane in $(tmux list-panes -a -F '#{pane_id}' 2>/dev/null); do
    if "$HOME/.config/tmux/codex-transcript.py" --pane "$pane" --out /tmp/codex-transcript-probe.md >/dev/null 2>&1; then
      TMUX_PANE="$pane" tmux run-shell -b "TMUX_PANE=$pane exec $HOME/.config/tmux/open-transcript.sh --pane $pane"
      return 0
    fi
  done
  return 1
}

# kovulmus kabuk: ic tmux sunucusu canli ise dogrudan kullan
if [[ "${TMUX:-}" == *","* ]] && tmux display-message -p '#{pane_id}' >/dev/null 2>&1; then
  pane=$(tmux display-message -p '#{pane_id}')
  ident=$("$HOME/.config/tmux/ctrl-n.sh" "$pane" x identity 2>/dev/null) || ident=
  if [[ -n "$ident" ]]; then
    tmux run-shell -b "exec $HOME/.config/tmux/open-transcript.sh --pane $pane"
  else
    tmux switch-client -T root 2>/dev/null || true
    tmux run-shell -b "$HOME/.config/tmux/dump-scrollback.sh $pane"
  fi
  exit 0
fi

# tmux'un icindeki kabuk: tmux davranisina devret (C-n gonder)
if [[ "$pp_comm" == *tmux* ]]; then
  exec kitty @ send-text '\x0e'
fi

# tmux'suz kabuk: ondeki is codex ise tam konusmayi acar
if [[ -n "$ppid" && "$ppid" != "1" ]]; then
  leader=$(fg_leader "$ppid") || leader=
  if [[ -n "$leader" ]]; then
    if [[ "$leader" == "$ppid" ]]; then
      source_pid=$ppid
    else
      source_pid=$leader
    fi
    if "$HOME/.config/tmux/codex-transcript.py" --out /tmp/codex-transcript-shell.md --shell-pid "$source_pid" >/dev/null 2>>/tmp/codex-ctrl-n.log; then
      exec kitty launch --type=overlay --allow-remote-control --cwd=current /bin/cat /tmp/codex-transcript-shell.md '|' \
        ~/.config/kitty/scrollback-nvim-transcript.sh
    fi
    log "source=$source_pid cozumlenemedi"
  else
    log "ondeki is bulunamadi ppid=$ppid"
  fi
  exit 1
fi

# tmux kovulmadi: dis tmux'ta bu pencereyi gosteren pane'de kodex var mi?
if [[ -n "${TMUX:-}" ]]; then
  open_outer && exit 0
  log "dis tmux pane cozulemedi"
  exit 1
fi

exit 1
