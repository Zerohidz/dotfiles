# dotfiles

Yeni bir makinede (macOS ya da Linux):

```sh
git clone git@github.com:zerohidz/dotfiles ~/.dotfiles
~/.dotfiles/install.sh -n   # önce ne yapacağını gör
~/.dotfiles/install.sh
```

`install.sh` sistemi algılar, eksik araçları kurar (Homebrew / pacman), paketleri `$HOME`'a stow'lar, çakışan dosyaları `~/.dotfiles-backup/` altına taşır ve fish'i login shell yapar.

| Paket | Sistem | İçerik |
|---|---|---|
| shell | ikisi | fish; kişisel ayarlar macOS'ta `~/.zshrc`, Linux'ta `~/.bashrc` ([shell/README.md](shell/README.md)) |
| kitty | ikisi | ortak `kitty.conf`, sona `macos.conf` / `linux.conf` ekleniyor |
| tmux, yazi, chawan | ikisi | |
| hypr | Linux | `bindings.lua` (`bindings.conf` eski, stow'lanmaz) |
| iwd, keyd | Linux, `/etc` | yalnız `./install.sh --system` ile, sudo |

Tek paket: `./install.sh kitty tmux`. Elle: `stow --dir=<paket>/home --target="$HOME" zerohidz`.
