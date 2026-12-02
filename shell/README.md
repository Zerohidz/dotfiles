# Shell (fish)

macOS ve Linux'ta aynı kurulum. Repo kökünden `./install.sh` (ya da yalnız bu paket için `./install.sh shell`) şunları yapar:

- Araçlar: macOS'ta `brew install fish nvm jenv zoxide stow eza`, Linux'ta (Arch/Omarchy) `pacman -S --needed fish python zoxide eza stow`. `/usr/bin/python3` macOS'ta Apple Command Line Tools ile gelir.
- `stow --dir=shell/home --target="$HOME" --no-folding zerohidz`. `home/zerohidz` hedef kullanıcı adı değil, staging dizinidir. `--no-folding` şart: `~/.config/fish` tek symlink olursa fish `fish_variables` ve `conf.d` dosyalarını repoya yazar. Çakışan dosyalar `~/.dotfiles-backup/<zaman>/` altına taşınır.
- Fish'i `/etc/shells` listesine ekler ve `chsh -s <fish>` ile login shell yapar. Değişiklik bir sonraki girişte geçerli olur. Linux'ta SDDM fish login shell'ini destekler: oturum ortamını `/etc/profile` ve `~/.profile` üzerinden kurar.
- macOS: `~/.nvm` dizinini açar. Varsayılan Node'u `nvm install --lts` ve `nvm alias default "$(nvm current)"` ile seç. JDK'ları `jenv add <JDK_HOME>` ve `jenv global <sürüm>` ile ekle, sonra `jenv enable-plugin export` çalıştır. Linux'ta Node ve diğer araçları mise yönetir; oturum PATH'inde mise shims zaten var.

Kişisel export/alias/function tanımları sistemin varsayılan shell'inde kalır; fish onları oradan okur (`helpers/shell_bridge.py`):

| Sistem | Kaynak | Okuyan |
|---|---|---|
| macOS | `~/.zshrc` (bu pakette) | `zsh -f` |
| Linux | `~/.bashrc` (Omarchy'nin alias'ları dahil); kişisel Linux ayarları bu paketteki `~/.config/shell/linux.sh`'ta | `bash --norc +m -i`, çünkü `.bashrc` etkileşimsiz shell'de hemen döner |

İki sistemde ortak olan kişisel komutlar (`y`, `n`, `nt`, `t`, `ls`, `d`, `c`, `w`, `b`, `bb`, `bg`, `tmux`, `codex`) tek dosyada durur: `~/.config/shell/commands.sh`. Bu dosyayı `.zshrc` ve `.bashrc` okur; `install.sh` Linux'ta `.bashrc`'ye `linux.sh` ve `commands.sh` için gereken `source` satırlarını kendisi ekler (`.bashrc` Omarchy'nin dosyası olduğu için repoda değil). Dosya bash ve zsh'te aynı çalışacak biçimde yazılı, Omarchy'nin aynı adlı alias'larını (`c`, `d`, `t`, `ls`) ezer. Gereken araçlar: `chawan` (`b`, `bb`, `bg`), `ddgr` (`d`), npm paketi `wikit` (`w`).

`FISH_BRIDGE_SHELL=zsh|bash` ve `FISH_BRIDGE_RC=<dosya>` ile değiştirilebilir. Export'lar fish ortamına kopyalanır. Her alias ya da fonksiyon için aynı adlı bir fish fonksiyonu tanımlanır; bu fonksiyon komutu tanımlandığı shell'de çalıştırır, cd ve export değişiklikleri fish'e geri gelir. Değişiklikleri `source ~/.zshrc` / `source ~/.bashrc` ya da `zsh-sync` ile yenilersin.

Bash'te shell entegrasyonu olan fonksiyonlar aktarılmaz; fish bunların kendi karşılığını kullanır: prompt (starship), mise, zoxide (`z`, `zi`, `cd`), `pushd`/`popd`, bash-completion ve fzf tuş atamaları. Bunlar tanımlandıkları dosyadan tanınır (`BASH_INTEGRATIONS`). `.zshrc`'deki Homebrew yolları yalnız var olduklarında eklenir; jenv yalnız kuruluysa yüklenir. nvm sırasıyla `$NVM_DIR`, Homebrew ve `/usr/share/nvm` altında aranır.

Kitty'de tmux dışında `Ctrl+N` scrollback'i Neovim pager'ında açar (`~/.config/kitty/scrollback-nvim.sh`).

TTY'de fish ilk prompt'u hemen açar. Ayar aktarımı ve jenv/zoxide kurulumu, özel geçici dizinde çalışan bir worker'da hazırlanır; bitince sonuç ana shell'e uygulanır. İlk komut gerekirse bu hazırlığı bekler. Git prompt bilgisi arka planda güncellenir, Java seçimi cache'ten okunur. NVM yalnız çağrıldığında yüklenir; seçili varsayılan Node başlangıç PATH'ine eklenir. TTY olmayan interactive fish aynı ayarları senkron yükler. Zsh prompt'u, ertelenmiş completion ve vendor'lanmış zsh-defer birlikte tutulur. Makineye özel `.zprofile`, Node/JDK kurulumları ve runtime cache dosyaları pakete dahil değildir. Kişisel komutların kullandığı ek araçları (ddgr, wikit, chawan, opencode…) ayrıca kur. `tmux` wrapper'ı `~/.config/tmux/client.sh` varsa onu kullanır, yoksa doğrudan `tmux` çalıştırır.
