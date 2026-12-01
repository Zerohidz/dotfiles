# Terminal navigation

`C-n` forwards to a foreground Vim/Neovim first. In Claude Code it enters the
existing `claude-nav` table; in interactive Codex it enters `codex-nav`, in an
interactive opencode TUI it enters `opencode-nav`; the status bar displays `NAV`.
In a plain shell it opens the existing scrollback pager.

Codex uses its native fullscreen transcript controls:

| NAV key | Native key |
| --- | --- |
| `C-u`, `k` | PageUp |
| `C-d`, `j` | PageDown |
| `gg` | Ctrl+Home |
| `G` | Ctrl+End |
| `.`, `/` | F3 search; query input |
| `C-n`, `Enter` | Full-conversation pager (rollout → Markdown in Neovim) |
| `i`, `a`, `q`, Escape | Leaves transcript NAV |

`C-n`/`Enter` runs `codex-transcript.py`: it resolves the pane's Codex thread
(open rollout file via `lsof`, falling back to process start time vs
`session_meta.timestamp`), renders every user/agent message and one-line tool
summaries, and opens the result in a fullscreen Neovim pager. With the tmux
wrapper in `shell/`, Kitty forwards `Ctrl+N` to the attached tmux client.
In a plain Kitty shell, the key opens the window's scrollback.

These mappings target Codex fullscreen CLI (validated with 0.160.1). Custom Codex
keybindings can change the native actions. Search opens in query input mode: all text including `n`, `N` and `q` is literal.
Enter accepts the currently highlighted incremental match and enables search NAV
without advancing it. Then `n` selects the next match and `N` selects the previous
match. `i`/`a` return to editing the query; `q`/Escape close search. In query input,
Escape/`C-c` close search and `C-n` enables search NAV. Bracketed paste keeps its
contents in query input, including embedded newlines.

Search navigation is bound to the client, pane and Codex process identity. Changing
panes, exiting Codex or restarting it resets stale search navigation to root;
it never synthesizes Enter into a replacement shell. Composer input stays native. `C-u`/`C-d` remain native input keys before entering NAV.

The adapter checks executable names (including Node's first script argument),
process state, and the terminal foreground process group when available. An
incidental `codex` argument, background/suspended process, or noninteractive CLI
subcommand does not activate Codex navigation. The invoking client and pane are
explicitly targeted; two attached clients do not change each other's key table.
`ps args` cannot preserve shell quoting: a prompt beginning with a subcommand
name can look like a real subcommand. Use `codex -- 'review this code'` in that case.

opencode (validated with 2.0.25) has no transcript search, and its raw `C-d`
quits the app while `Esc` interrupts the running response. `opencode-nav` never
forwards those keys; it translates NAV keys to opencode's native session scroll
controls:

| NAV key | Native action |
| --- | --- |
| `C-u` / `C-d` | `Ctrl+Alt+U` / `Ctrl+Alt+D` — half page up / down |
| `k` / `j` | `PageUp` / `PageDown` — full page |
| `gg` / `G` | `Alt+Home` / `Ctrl+Alt+G` — first / last message |
| `.`, `/` | Status message only (no transcript search in opencode) |
| `C-n` | Opens the scrollback pager |
| `i`, `a`, `q`, Escape | Leaves NAV; nothing is sent to opencode |

opencode's defaults live in `tui.json`; newer versions also alias these actions as
`messages_half_page_*`, `messages_first` and `messages_last` while the `session.*`
keys above keep working. A custom `tui.json` override, or an upgrade that changes
the native keys, requires updating the adapter. Detection accepts the `opencode`
executable (including node/bun wrappers); `run`, `serve`, `mini`, `session`,
`auth` and similar subcommands do not activate navigation. When several agents
share a TTY, priority is Vim > Claude > Codex > opencode.

Run regression tests from the dotfiles repository:

```sh
python3 -m unittest discover -s tmux/tests -v
```

Tests use process fixtures and a separate tmux server with a real attached PTY
client. They check navigation bytes, NAV status, query/accept/navigation transitions, multiline paste,
stale pane/process guards, Vim
priority, Claude/Codex/opencode dispatch and false positives; they never change an
existing tmux server. The full native Codex transcript UI also needs an interactive check.
