#!/usr/bin/env bash
# C-n: editor > foreground CLI navigation > plain-shell scrollback.
set -u
pane_id="${1:?pane id required}"
client_name="${2:?client name required}"
pane_tty=$(tmux display-message -p -t "$pane_id" '#{pane_tty}')
# tpgid is the terminal foreground process group (Linux and macOS ps).
# Zero/-1 means unavailable: keep executable/state checks as a fallback.
procs=$(ps -o state=,pgid=,tpgid=,pid=,comm=,args= -t "$pane_tty" 2>/dev/null)
agent=$(awk -v identity="${3:-}" '
function basename(path) { sub(/^.*\//, "", path); return path }
# opencode with no subcommand (an optional directory) is the fullscreen TUI;
# "mini" is an inline UI with different keys.
function opencode_tui(first,   i) {
  for (i = first; i <= NF; i++) {
    if ($i == "--") return 1
    if ($i ~ /^(--help|-h|--version|-v|--completions|--wizard)$/) return 0
    if ($i ~ /^(--server|--session|-s|--prompt|--log-level)$/) { i++; continue }
    if ($i ~ /^-/) continue
    return $i !~ /^(upgrade|update|uninstall|acp|api|debug|auth|mcp|plugin|models|stats|mini|run|session|service|reload|pair|serve|web|export|import|github|agent)$/
  }
  return 1
}
{
  if ($1 ~ /[TXZ]/ || ($3 > 0 && $2 != $3)) next
  executable = basename($5)
  if (executable ~ /^g?(view|l?n?vim?x?)(diff)?$/) { vim = 1; next }
  if (executable == "claude") claude = 1
  first = 7
  name = executable
  if (executable == "node" || executable == "nodejs" || executable == "bun") {
    # args starts with argv[0]; only the first script argument identifies a CLI.
    # Node options requiring values are skipped explicitly, never arbitrary args.
    while (first <= NF && $first ~ /^-/) {
      if ($first ~ /^(--require|-r|--import|--loader|--experimental-loader)$/) first += 2
      else if ($first ~ /^(--eval|-e|--print|-p)$/) { first = NF + 1; break }
      else first++
    }
    if (basename($first) == "claude" || basename($first) == "claude.js") claude = 1
    name = basename($first)
    sub(/\.js$/, "", name)
    first++
  }
  if (name == "opencode") { if (opencode_tui(first)) opencode = 1; next }
  if (name != "codex") next
  interactive = 1
  for (i = first; i <= NF; i++) {
    if ($i ~ /^(exec|e|review|app-server|app-server-bridge|exec-server|mcp|mcp-server|login|logout|completion|debug|apply|a|sandbox|features|help|cloud|update|doctor|archive|delete|unarchive|agents|plugin|app|queue|migrate-rollouts|remote-control)$/) {
      interactive = 0
      break
    }
    # First positional argument can be a prompt, not a subcommand.
    if ($i == "--") break
    if ($i ~ /^(--help|-h|--version|-V)$/) { interactive = 0; break }
    if ($i !~ /^-/) break
    if ($i ~ /^(--config|-c|--profile|-p|--model|-m|--sandbox|-s|--ask-for-approval|-a|--cd|-C|--image|-i|--add-dir|--enable|--disable|--remote|--remote-auth-token-env|--local-provider)$/) i++
  }
  if (interactive) { codex = 1; codex_pid = $4 }
}
END { if (vim) print "vim"; else if (claude) print "claude"; else if (codex) print (identity == "identity" ? codex_pid : "codex"); else if (opencode && identity != "identity") print "opencode" }
' <<<"$procs")
if [[ "${3:-}" == identity ]]; then
  if [[ "$agent" =~ ^[0-9]+$ ]]; then
    started=$(ps -p "$agent" -o lstart= 2>/dev/null)
    [[ -n "$started" ]] && printf '%s:%s\n' "$agent" "$started"
  fi
  exit 0
fi
case "$agent" in
  vim) tmux send-keys -t "$pane_id" C-n ;;
  claude) tmux switch-client -c "$client_name" -T claude-nav ;;
  codex) tmux switch-client -c "$client_name" -T codex-nav ;;
  opencode) tmux switch-client -c "$client_name" -T opencode-nav ;;
  *) "$HOME/.config/tmux/dump-scrollback.sh" "$pane_id" ;;
esac
