# Chawan

Chawan 0.5.0 configuration with Turkish-Q physical key mappings and cursor
jumplists. This repository uses a `home/zerohidz` staging root; the username is
part of the repository layout, not the target machine's `$HOME`.

Install Chawan (`brew install chawan` on macOS; use your distribution package
on Linux), then from the repository root:

```sh
stow --dir=chawan/home --target="$HOME" zerohidz
```

Back up existing files before installing the symlinks. `config.toml` loads
`jumplist.js` from its own config directory. Both files must be installed.

- `o`: open current page in the default GUI browser (`open` on macOS, `xdg-open` on Linux).
- `ğ` / `ü`: previous / next link; `Ğ` / `Ü`: previous / next paragraph.
- `.` / `:`: forward / backward search; `ö` / `ç`: previous / next buffer.
- `Ctrl+o`: older cursor jump; `Ctrl+i` / `Tab`: newer cursor jump.
- `D`: Chawan's default discard buffer.

Cursor history is in memory, separate for each buffer, capped at 100 saved
positions in total. It records gg/G, link/paragraph movements and searches;
ordinary cursor motions do not add entries. Canceled/no-op jumps do not add an
entry; a new jump after going back discards the forward branch. Closed pages are
not reopened, and no network request is made by history traversal. Mark jumps,
mouse movements and custom commands are outside the recorded history scope.

Chawan 0.5 does not parse native `C-ı` correctly. A raw CSI-u Ctrl+dotless-ı
sequence is bound as well; it works only if the terminal sends `ESC[305;5u`.
The real physical keyboard delivery depends on the terminal and is unverified.
Legacy Ctrl+i and Tab share one byte. These navigation mappings do not alter
text entry in form/search fields. Searches retain Chawan's regular expression
semantics.

Optional zsh search helpers (macOS and Linux; add manually to `~/.zshrc`).
These require `cha` on `PATH`; `bg` also requires Python 3:


```sh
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
```

`b kitty` searches DuckDuckGo; `bb kitty` searches Brave. Google may require
JavaScript or reject a terminal browser, so `bg` is not a guaranteed working
search provider. These helpers are documented only; this package does not
modify shell configuration.
