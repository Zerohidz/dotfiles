# dotfiles

## Yeni Omarchy makinesi

Önce Omarchy'yi kur, sonra GitHub'a SSH anahtarını ekle (repolar `git@github.com` ile çekiliyor):

```sh
git clone git@github.com:Zerohidz/dotfiles ~/.dotfiles
~/.dotfiles/install.sh -n      # önce ne yapacağını gör
~/.dotfiles/install.sh         # hiçbir şey sormadan kurar (--ask: pacman/yay sorularını göster)
~/.dotfiles/install.sh --basic # sunucu/ikinci makine: paketlerden yalnız packages/basic.txt (ayarlar, nvim, kanata yine tam)
```

Linux'ta argümansız `install.sh` sırasıyla şunları yapar (tek adım için `--packages`, `--extras`, `--system`; yalnız stow için paket adı, ör. `./install.sh hypr`):

1. Omarchy kanalını sorar (stable / rc / edge; `--channel=edge` ile önceden verilebilir, `packages/omarchy-channel` eski makinenin kanalı). Farklıysa paketlerden önce `omarchy-channel-set` çalışır, böylece her şey bir kez doğru kanaldan iner. `omarchy-*` paketleri hiçbir listede yok, kanal belirler.
2. `--packages`: `packages/pacman.txt` (pacman) ve `packages/aur.txt` (yay, tek tek) kurar. Omarchy'nin kendi paketleri listede yok, Omarchy kurulumu getiriyor. `packages/hardware.txt` (bu makinenin ASUS/NVIDIA/bootloader paketleri) kurulmaz, bakıp elle seç.
3. Ayar paketlerini `$HOME`'a stow'lar. Çakışan dosyalar `~/.dotfiles-backup/<zaman>/` altına taşınır, silinmez.
4. `--extras`: `~/.config/nvim` ([nvim](https://github.com/Zerohidz/nvim)) ve `~/dev/kanata-setup` repolarını klonlar, `packages/omarchy-plugins.txt` eklentilerini ve `packages/omarchy-themes.txt` temalarını kurar. Temalar uygulanmaz, Omarchy menüsünden seçilir.
5. `--system` (sudo): `/etc/iwd` ve kanata system servisi (`kanata-setup/linux/install.sh`, `~/.config/kanata/kanata.kbd` → `kanata-setup/config.kbd`).
6. fish'i login shell yapar.

Kurulumdan sonra: `monitors.lua` makineye özel olduğu için repoda değil, `~/.config/hypr/monitors.lua`'yı yeni ekrana göre ayarla.

## macOS

Aynı iki komut (`git clone` + `install.sh`). Paketler `packages/Brewfile`'dan (`brew bundle`) gelir, ortak ayarlar (shell, kitty, tmux, yazi, chawan) stow'lanır, nvim klonlanır. Omarchy, kanata ve `/etc` adımları yok (kanata'nın macOS kurulumu henüz yok).

Brewfile'ı Mac üretir: Mac'te `./update.sh --commit` (`brew bundle dump`). İlk sefer bunu yapmadan `install.sh` paket adımını atlar.

## Windows

Arch/AUR paketleri yerine winget; Linux'a özel ayarlar (hypr, Omarchy, kitty, tmux, fish) yok.

```powershell
winget install --id Git.Git -e          # sonra yeni bir PowerShell aç
git clone git@github.com:Zerohidz/dotfiles $HOME\.dotfiles
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\install.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\install.ps1
```

- Paketler için kurulumda sorar (ya da `-Setup temel|full`): **temel** = `packages/winget.txt` (git, nvim, neovide, ripgrep, fd, fzf, yazi, zoxide, eza); **full** = temel + `packages/winget-full.txt` (zig: treesitter derleyicisi, node: bazı LSP'ler, lazygit). `-DryRun`'da ve etkileşimsiz çalışmada temel.
- Font: CaskaydiaMono Nerd Font (nvim/Neovide config'inin istediği), nerd-fonts sürümünden yalnız bu kullanıcıya kurulur, yönetici gerekmez.
- yazi ayarları `%APPDATA%\yazi\config`'e, Neovide ayarı `%APPDATA%\neovide\config.toml`'a symlink'lenir. Symlink için Geliştirici Modu açık olmalı (Ayarlar → Sistem → Geliştiriciler için) ya da yönetici PowerShell; yoksa kopyalanır.
- nvim → `%LOCALAPPDATA%\nvim` (klon).
- kanata → `~\dev\kanata-setup` klonu, Task Scheduler görevi, config doğrudan repodaki `config.kbd`'den okunur. Klavye düzenini güncellemek: `git -C ~\dev\kanata-setup pull`, sonra `Start-ScheduledTask kanata` (ya da oturumu kapatıp aç).
- PowerShell profili: ortak alias'ların karşılıkları (`powershell/profile.ps1`: `y`, `n`, `nt`, `ls`=eza, `cd`=zoxide, `c`, `codex`; zsh'teki gibi ok tuşuyla geçmiş arama, Tab menüsü). Varsayılan shell değişmez. Profil yüklenebilsin diye yalnız bu kullanıcının yürütme ilkesi `RemoteSigned` yapılır. fish Windows'ta yalnız WSL/Cygwin/MSYS2 ile çalıştığı için yok.
- Tek adım: `install.ps1 -Only nvim,kanata` (adımlar: packages, font, links, profile, nvim, kanata).
- Ödünç bilgisayardan temizlemek: profil dosyalarından (`Belgeler\WindowsPowerShell` ve `Belgeler\PowerShell` altındaki `Microsoft.PowerShell_profile.ps1`) `# dotfiles` satırını sil, `Set-ExecutionPolicy -Scope CurrentUser Undefined`, `Unregister-ScheduledTask kanata -Confirm:$false`, `~\.dotfiles` ve `~\dev\kanata-setup`'ı sil.

## nvim

Ayrı repo ([Zerohidz/nvim](https://github.com/Zerohidz/nvim)), kendi geçmişiyle yürür; dotfiles üç sistemde de onu klonlar (Linux/macOS `~/.config/nvim`, Windows `%LOCALAPPDATA%\nvim`). Değişiklikleri o repoda commit/push et.

## Bu makinede bir şey değişince

```sh
./update.sh            # paket/eklenti/tema listelerini yenile, kopan bağları ve farkı göster
./update.sh --commit   # + commit, push
```

Listeler şöyle çıkar: `pacman.txt` = `pacman -Qqen` (elle kurulan resmi depo paketleri), `aur.txt` = `pacman -Qqem` (hiçbir depoda olmayan, yani AUR). İkisinden de Omarchy'nin kendi listesi ve `hardware.txt` düşülür. Kaldırdığın paket listeden de çıkar. Kurulu olmasa da listede kalması gerekene satır sonunda `# sabit` yaz.

Yeni bir program ayarını takibe almak elle: dosyayı `<paket>/home/zerohidz/<yol>` altına kopyala, `./install.sh --adopt <paket>`.

## Kopan bağlar

Omarchy ve bazı programlar ayar dosyasını yeni dosya yazıp taşıyarak kaydeder. Bu durumda symlink kopar, canlı dosya bağımsız bir kopyaya döner ve repo geride kalır (`bindings.lua` ve `shell.json` böyle). Arada bir kontrol et:

```sh
./install.sh --check          # kopuk/eksik bağları listeler
./install.sh --adopt hypr     # canlı dosyayı pakete al, yeniden bağla → git diff, commit
```

## Paketler

| Paket | Sistem | İçerik |
|---|---|---|
| shell | ikisi | fish; kişisel ayarlar macOS'ta `~/.zshrc`, Linux'ta `~/.bashrc` ([shell/README.md](shell/README.md)) |
| kitty | ikisi | ortak `kitty.conf`, sona `macos.conf` / `linux.conf` ekleniyor |
| tmux, yazi, chawan | ikisi | |
| hypr | Linux | `hyprland.lua`, `bindings.lua`, `input.lua`, `looknfeel.lua`, `autostart.lua` (`monitors.lua` yok; `bindings.conf` eski, stow'lanmaz) |
| omarchy | Linux | bar/shell (`shell.json`: açık eklentiler, bar düzeni), idle/kilit süreleri (`sandman.json`, `shell.json` idle), bar görünüm toggle'ları (`~/.local/state/omarchy/toggles`), varsayılan terminal (`xdg-terminals.list`), kendi temaların (hackerspace, haikyuu, konya-hackerspace) |
| neovide | ikisi | `config.toml` (Windows'ta install.ps1 bağlar) |
| agent-setup | ikisi | Ortak skill kaynakları, hook betikleri, OpenCode eklentisi ve MCP bağımlılıkları |
| opencode | ikisi | `cli.json`, `AGENTS.md`, agent ve komut tanımları, skill bağlantıları ve TUI eklentisi |
| codex | ikisi | `AGENTS.md`, `RTK.md`, tuş atamaları, agent tanımları ve skill bağlantıları |
| autoupdate | Linux | haftalık `omarchy update` hatırlatıcısı (systemd user timer) |
| bin | Linux | `~/.local/bin` kişisel betikleri (claude-pro, animecix, ...) |
| scripts | Linux | `~/Scripts`, `~/scripts` (API anahtarı taşıyan `deepseek` ve `glm` repoda değil) |
| iwd | Linux, `/etc` | yalnız `./install.sh --system` ile, sudo |

Klavye düzeni (kanata) ayrı repoda: [kanata-setup](https://github.com/Zerohidz/kanata-setup), Windows kurulumu da orada.

Tek paket: `./install.sh kitty tmux`. Elle: `stow --dir=<paket>/home --target="$HOME" zerohidz`.

## Codex ve OpenCode

`./install.sh agent-setup codex opencode` ile ortak skill ve hook kaynaklarını, iki aracın agent tanımlarını ve arayüz ayarlarını bağla. MCP bağımlılıklarını kurmak için `npm ci --prefix "$HOME/.local/share/agent-setup/tools"` çalıştır. Codex için `$HOME/.local/share/agent-setup/bin` PATH üzerinde olmalı.

`codex/config.toml` ve `opencode/opencode.jsonc` içindeki taşınabilir ayarları mevcut kullanıcı dosyalarıyla birleştir. `codex/hooks.json` kopyası RTK ve `agent-setup` betiklerini kullanır. Mevcut hook ayarlarına birleştirip Codex'te gözden geçir.

Kimlik bilgileri, özel sağlayıcı ve sertifika ayarları, yerel güven ve izin kayıtları, kurulu sistem eklentileri, kişisel bellek ve oturum verileri yerelde tutulur.
