#!/usr/bin/env bash
# Kurulum: dotfiles paketlerini $HOME'a stow'lar, eksik araçları kurar, fish'i login shell yapar.
# macOS (Homebrew) ve Linux (Arch/Omarchy) için aynı komut:
#
#   ./install.sh              # her şey: Linux'ta paketler, ayarlar, repolar, eklentiler, kanata
#   ./install.sh -n           # yalnız ne yapılacağını göster
#   ./install.sh shell kitty  # yalnız adı verilen ayar paketlerini stow'la, başka bir şey yapma
#   ./install.sh --packages   # yalnız bu adım (+ ayarların stow'u); birden fazla verilebilir:
#   ./install.sh --extras     #   nvim + kanata-setup repoları, Omarchy eklenti/temaları
#   ./install.sh --system     #   /etc paketleri (iwd) + kanata system servisi, sudo ile
#   (sudo şifresi başta bir kez sorulur, kurulum boyunca tekrar sorulmaz; hatalar sonda listelenir)
#   ./install.sh --basic      # paketlerden yalnız packages/basic.txt (sunucu/ikinci makine); ayarlar, nvim,
#                             #   kanata, kısayollar yine tam kurulur
#   ./install.sh --ask        # paket kurulumunda pacman/yay sorularını göster (varsayılan: hiçbir şey sormaz)
#   ./install.sh --channel=edge # Omarchy kanalı (stable|rc|edge); verilmezse sorar
#   ./install.sh --check      # symlink'i kopmuş (programın yeniden yazdığı) dosyaları listele
#   ./install.sh --adopt hypr # kopan canlı dosyaları pakete geri al, yeniden symlink'le
#
# Çakışan gerçek dosyalar silinmez: ~/.dotfiles-backup/<zaman>/ altına taşınır.
set -euo pipefail

DOTFILES=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DRY=0
SYSTEM=0
PKGS=0
EXTRAS=0
CHECK=0
ADOPT=0
CHANNEL=
YES=1
BASIC=0
SELECTED=()
for arg in "$@"; do
  case $arg in
    -n|--dry-run) DRY=1 ;;
    --system) SYSTEM=1 ;;
    --packages) PKGS=1 ;;
    --extras) EXTRAS=1 ;;
    --all) SYSTEM=1 PKGS=1 EXTRAS=1 ;; # eski ad; artık varsayılan
    --check) CHECK=1 ;;
    --adopt) ADOPT=1 ;;
    --channel=*) CHANNEL=${arg#--channel=} ;;
    -y|--yes) YES=1 ;; # eski ad; artık varsayılan
    --ask) YES=0 ;;
    --basic) BASIC=1 ;;
    -h|--help) sed -n '2,19p' "$0"; exit 0 ;;
    -*) echo "Bilinmeyen seçenek: $arg" >&2; exit 2 ;;
    *) SELECTED+=("$arg") ;;
  esac
done

case $(uname -s) in
  Darwin) OS=macos ;;
  Linux) OS=linux ;;
  *) echo "Desteklenmeyen sistem: $(uname -s)" >&2; exit 1 ;;
esac

# Hiçbir adım ya da paket seçilmediyse her şeyi yap (yeni makine). Adım seçildiyse yalnız o;
# paket adı verildiyse yalnız o paketlerin stow'u (araç kurulumu, login shell de yok).
if ((!PKGS && !EXTRAS && !SYSTEM && !CHECK && !ADOPT && ${#SELECTED[@]} == 0)); then
  # --basic tek başına verilirse de "her şey" kurulur, yalnız paket listesi küçülür.
  PKGS=1 EXTRAS=1
  [[ $OS == linux ]] && SYSTEM=1 # macOS'ta /etc paketi ve kanata yok
fi

# Paketler: <paket>/home/zerohidz/<$HOME'a göre yol>. "zerohidz" kullanıcı adı değil, staging kökü.
COMMON=(shell kitty tmux yazi chawan neovide agent-setup opencode codex)
LINUX_ONLY=(hypr autoupdate omarchy bin scripts)
SYSTEM_PACKAGES=(iwd) # <paket>/etc/..., hedef /

# Ayrı repolar: kendi geçmişleri var, dotfiles yalnız klonlar.
NVIM_REPO=git@github.com:Zerohidz/nvim.git
KANATA_REPO=git@github.com:Zerohidz/kanata-setup.git
KANATA_DIR=$HOME/dev/kanata-setup

# hypr: bindings.conf Lua öncesinden kalma, Omarchy artık bindings.lua okuyor.
declare -A IGNORE=([hypr]='bindings\.conf')
# Klasörler hiçbir pakette bütünüyle symlink'lenmez (stow "folding"): hedef klasör yeni makinede
# yoksa stow onu repoya bağlar, sonra oraya yazan her program (ör. ~/.local/bin'e kurulan araçlar,
# yazi eklentileri, fish_variables) repoya yazar. Dosyalar tek tek bağlanır.

if ((${#SELECTED[@]})); then
  PACKAGES=("${SELECTED[@]}")
else
  PACKAGES=("${COMMON[@]}")
  [[ $OS == linux ]] && PACKAGES+=("${LINUX_ONLY[@]}")
fi

run() {
  if ((DRY)); then
    printf '[dry-run] %q' "$1"; shift; printf ' %q' "$@"; printf '\n'
  else
    "$@"
  fi
}

# --- Araçlar -----------------------------------------------------------------
# fish açılışta kişisel ayarları sistemin varsayılan shell'inden okur: macOS'ta ~/.zshrc (zsh),
# Linux'ta ~/.bashrc (bash). Bkz. shell/README.md.
# Yeni Omarchy sürümleri claude/codex/opencode/copilot/gh'yi mise ile de verir (/etc/mise/conf.d/
# omarchy-tools.toml, ilk çalıştırmada indirilir) ve mise PATH'te /usr/bin'den önce gelir: pacman
# paketi kuruluyken ikinci kopya olur. Pacman'den kurulu olanları mise'de kapat (disable_tools).
# claude/codex için Omarchy'nin hesap seçici wrapper'ı kalır; o da PATH'teki gerçek ikiliyi
# (/usr/bin) çalıştırır.
mise_skip_pacman_dupes() {
  [[ -f /etc/mise/conf.d/omarchy-tools.toml ]] && command -v mise >/dev/null || return 0
  local pair tool pkg current
  current=$(mise settings get disable_tools 2>/dev/null || echo '[]')
  for pair in claude:claude-code codex:openai-codex opencode:opencode copilot:github-copilot-cli gh:github-cli; do
    tool=${pair%%:*} pkg=${pair#*:}
    grep -q "^$tool[[:space:]]*=" /etc/mise/conf.d/omarchy-tools.toml || continue
    pacman -Qq "$pkg" >/dev/null 2>&1 || continue
    [[ $current == *"\"$tool\""* ]] && continue
    echo "  mise'de kapatılıyor (pacman'deki $pkg kullanılacak): $tool"
    run mise settings add disable_tools "$tool"
    run rm -rf "$HOME/.local/share/mise/installs/$tool"
  done
  run mise reshim >/dev/null 2>&1 || true
}

# Claude Code'un yerel ikilisi x86-64-v3 (AVX2, POPCNT...) ister; eski işlemcide (ör. Core 2)
# "Illegal instruction" ile çöker, hiçbir yeni sürüm çalışmaz (anthropics/claude-code #96402, #109184).
# Son JavaScript sürümü 2.1.112 Node ile çalışır: mise'nin yerel claude'u kapatılır, npm sürümü
# kurulur, otomatik güncelleme kapatılır (yoksa kendini yine çöken sürüme günceller).
CLAUDE_OLD_CPU_VERSION=2.1.112
claude_for_old_cpu() {
  [[ $OS == linux ]] && [[ -r /proc/cpuinfo ]] || return 0
  grep -qw avx2 /proc/cpuinfo && return 0
  command -v mise >/dev/null || { fail "claude: işlemci AVX2'siz, mise yok; eski sürüm kurulamadı"; return 0; }
  echo "→ claude: işlemcide AVX2 yok, yeni sürümler çöker; $CLAUDE_OLD_CPU_VERSION (Node) kuruluyor"
  [[ $(mise settings get disable_tools 2>/dev/null) == *'"claude"'* ]] || run mise settings add disable_tools claude
  run rm -rf "$HOME/.local/share/mise/installs/claude"
  run mise use -g node@22 "npm:@anthropic-ai/claude-code@$CLAUDE_OLD_CPU_VERSION" ||
    { fail "claude $CLAUDE_OLD_CPU_VERSION kurulamadı"; return 0; }
  run python3 - "$HOME/.claude/settings.json" <<'PYEOF'
import json, os, sys
p = sys.argv[1]
d = json.load(open(p)) if os.path.exists(p) else {}
d.setdefault("env", {})["DISABLE_AUTOUPDATER"] = "1"
# Eski istemci yeni modelleri tanımaz, varsayılanı eski kalır; Opus 5.5'i sunucu 2.1.280 altına
# vermiyor. Bu sürümle çalışan en yeni model (2026-12-03'te denendi).
d.setdefault("model", "claude-sonnet-5-5")
os.makedirs(os.path.dirname(p), exist_ok=True)
json.dump(d, open(p, "w"), indent=2)
PYEOF
  # antigravity (Google) da yerel ikili: PCLMUL'süz işlemcide çöker; mise boşuna indirmesin diye kapatılır.
  # (gemini-cli Node ile çalışıyor ama Google artık giriş izni vermiyor: yerine geçmez.)
  if ! grep -qw pclmulqdq /proc/cpuinfo; then
    [[ $(mise settings get disable_tools 2>/dev/null) == *'"antigravity-cli"'* ]] || run mise settings add disable_tools antigravity-cli
    run rm -rf "$HOME/.local/share/mise/installs/antigravity-cli"
  fi
  run mise reshim >/dev/null 2>&1 || true
}

install_tools() {
  local missing=() tool
  case $OS in
    macos)
      command -v brew >/dev/null || { echo "Önce Homebrew kur: https://brew.sh" >&2; exit 1; }
      for tool in fish nvm jenv zoxide stow eza chawan ddgr; do
        brew list --formula "$tool" >/dev/null 2>&1 || missing+=("$tool")
      done
      ((${#missing[@]})) && run brew install "${missing[@]}"
      run mkdir -p "$HOME/.nvm"
      ;;
    linux)
      command -v pacman >/dev/null || { echo "pacman yok: fish python zoxide eza stow chawan ddgr paketlerini elle kur." >&2; return; }
      for tool in fish python zoxide eza stow chawan ddgr; do
        pacman -Qq "$tool" >/dev/null 2>&1 || missing+=("$tool")
      done
      ((${#missing[@]})) && run sudo pacman -S --needed --noconfirm "${missing[@]}"
      mise_skip_pacman_dupes
      claude_for_old_cpu
      ;;
  esac
  # w: Vikipedi özeti (npm paketi). Omarchy'de global npm paketlerini mise tutar.
  if ! command -v wikit >/dev/null; then
    if [[ $OS == linux ]] && command -v mise >/dev/null; then
      # Kurmaya çalışılmaz: mise haftada 1000'den az indirilen npm paketini reddeder (wikit ~20),
      # ayrıca Omarchy node'u "lazy" tanımlar ve kurulmadan npm: araçları çözülemez.
      # Paketi onaylamak kullanıcının kararı.
      echo "w komutu için wikit kurulmadı (az indirilen npm paketi, onay gerekir). İstersen:" >&2
      echo "  mise install node@latest && mise use -g 'npm:wikit[allow_low_downloads=true]'" >&2
    elif command -v npm >/dev/null; then
      run npm install -g wikit
    else
      echo "npm yok: w komutu için wikit'i sonra kur (npm install -g wikit)." >&2
    fi
  fi
  return 0
}

# Linux'ta kişisel ayarların kaynağı ~/.bashrc; ortak komut dosyasını ona bağla.
# (macOS'ta ~/.zshrc paketin içinde ve dosyayı zaten okuyor.)
link_bashrc() {
  local linux='[[ -r "$HOME/.config/shell/linux.sh" ]] && source "$HOME/.config/shell/linux.sh"'
  local common='[[ -r "$HOME/.config/shell/commands.sh" ]] && source "$HOME/.config/shell/commands.sh"'
  [[ $OS == linux ]] || return 0
  # Sıra: linux.sh önce, commands.sh sonra (commands.sh Omarchy'nin ve önceki tanımları ezer).
  if ! grep -qF '.config/shell/linux.sh' "$HOME/.bashrc" 2>/dev/null; then
    echo "  ~/.bashrc: Linux'a özel ayarlar ekleniyor"
    ((DRY)) || printf "\n# Linux'a özel kişisel ayarlar (~/.dotfiles/shell). Fish de bunları buradan alır.\n%s\n" "$linux" >> "$HOME/.bashrc"
  fi
  if ! grep -qF '.config/shell/commands.sh' "$HOME/.bashrc" 2>/dev/null; then
    echo "  ~/.bashrc: ortak komutlar ekleniyor"
    ((DRY)) || printf '\n# Mac ile ortak kişisel komutlar (~/.dotfiles/shell). Fish de bunları buradan alır.\n%s\n' "$common" >> "$HOME/.bashrc"
  fi
}

# --- Stow --------------------------------------------------------------------
backup_root="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# Paketteki her dosya için hedefte başka bir şey varsa yedeğe taşı (stow çakışmada durur).
backup_conflicts() {
  local package=$1 root=$DOTFILES/$1/home/zerohidz rel target pattern=${IGNORE[$1]-}
  while IFS= read -r -d '' rel; do
    rel=${rel#./}
    [[ -n $pattern && $rel =~ ${pattern}$ ]] && continue
    target=$HOME/$rel
    [[ -e $target || -L $target ]] || continue
    [[ $(realpath -m -- "$target") == $(realpath -m -- "$root/$rel") ]] && continue
    echo "  yedek: ~/$rel"
    run mkdir -p "$(dirname -- "$backup_root/$rel")"
    run mv -- "$target" "$backup_root/$rel"
  done < <(cd "$root" && find . \( -type f -o -type l \) -print0)
}

# Elle ya da başka yoldan kurulmuş symlink'ler (mutlak, ../../home/... gibi dolambaçlı) doğru dosyayı
# gösterse de stow onları kendi bağı saymaz ve çakışma der; kaldırılır, stow kendi bağını kurar.
drop_absolute_links() {
  local package=$1 root=$DOTFILES/$1/home/zerohidz rel target
  while IFS= read -r -d '' rel; do
    rel=${rel#./}
    target=$HOME/$rel
    [[ -L $target ]] || continue
    [[ $(realpath -m -- "$target") == $(realpath -m -- "$root/$rel") ]] || continue
    # stow'un kendi yazacağı bağ zaten buysa dokunma: her çalıştırmada silip yeniden kurmak
    # Hyprland'in config'i boşlukta okuyup "module not found" vermesine yol açıyordu.
    [[ $(readlink -- "$target") == "$(realpath -ms --relative-to="$(dirname -- "$target")" -- "$root/$rel")" ]] && continue
    run rm -- "$target"
  done < <(cd "$root" && find . \( -type f -o -type l \) -print0)
}

# Eski kurulumlardan kalan, bütünüyle repoya bağlanmış klasörleri gerçek klasöre çevir
# (içindeki dosyaları stow ardından tek tek bağlar).
unfold_dirs() {
  local package=$1 root=$DOTFILES/$1/home/zerohidz rel target
  while IFS= read -r -d '' rel; do
    rel=${rel#./}
    target=$HOME/$rel
    [[ -L $target && -d $target ]] || continue
    [[ $(realpath -- "$target") == "$DOTFILES"/* ]] || continue
    echo "  klasör bağı açılıyor: ~/$rel"
    run rm -- "$target"
    run mkdir -p -- "$target"
  done < <(cd "$root" && find . -mindepth 1 -type d -print0)
}

stow_package() {
  local package=$1 args=(--dir="$DOTFILES/$package/home" --target="$HOME" --stow) # restow değil: doğru bağları söküp yeniden kurar, Hyprland arada config okur
  [[ -d $DOTFILES/$package/home/zerohidz ]] || { echo "Paket yok, atlandı: $package" >&2; return; }
  [[ -n ${IGNORE[$package]-} ]] && args+=(--ignore="${IGNORE[$package]}")
  args+=(--no-folding)
  echo "→ $package"
  unfold_dirs "$package"
  drop_absolute_links "$package"
  if ((ADOPT)); then
    # Canlı dosya repodakinin yerine geçer; farkı commit'ten önce git diff ile gör.
    run stow "${args[@]}" --adopt zerohidz
  else
    backup_conflicts "$package"
    run stow "${args[@]}" zerohidz
  fi
}

stow_system_package() {
  local package=$1
  [[ -d $DOTFILES/$package/etc ]] || return
  echo "→ $package (/etc, sudo)"
  run sudo stow --dir="$DOTFILES" --target=/ --restow "$package"
}

# --- Kontrol ------------------------------------------------------------------
# Programlar (Omarchy, editörler) dosyayı yeni dosya yazıp taşıyarak kaydedince symlink kopar,
# canlı dosya bağımsız kopyaya döner ve repo geride kalır.
check_package() {
  local package=$1 root=$DOTFILES/$1/home/zerohidz rel target pattern=${IGNORE[$1]-} bad=0
  [[ -d $root ]] || return 0
  while IFS= read -r -d '' rel; do
    rel=${rel#./}
    [[ -n $pattern && $rel =~ ${pattern}$ ]] && continue
    target=$HOME/$rel
    [[ $(realpath -m -- "$target") == $(realpath -m -- "$root/$rel") ]] && continue
    bad=1
    if [[ ! -e $target ]]; then echo "  yok:   ~/$rel"
    elif cmp -s "$target" "$root/$rel"; then echo "  kopuk (aynı içerik): ~/$rel"
    else echo "  kopuk (FARKLI):      ~/$rel"
    fi
  done < <(cd "$root" && find . \( -type f -o -type l \) -print0)
  ((bad)) && echo "  → $package: ./install.sh --adopt $package (canlıyı al) ya da ./install.sh $package (repodakini geri koy)"
  return 0
}

# --- Omarchy kanalı ---------------------------------------------------------------
# Kanal pacman deposunu ve omarchy / omarchy-dev paketini belirler. Paketler kurulmadan önce
# seçilir ki her şey bir kez, doğru kanaldan insin. (dev kanalı ~/omarchy checkout'u ister, burada yok.)
choose_channel() {
  [[ $OS == linux ]] && command -v omarchy-channel-current >/dev/null || return 0
  local current saved=""
  # SSH gibi login olmayan shell'de OMARCHY_PATH yok; omarchy betikleri set -u ile çöker.
  export OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
  current=$(omarchy-channel-current)
  [[ -r $DOTFILES/packages/omarchy-channel ]] && saved=$(<"$DOTFILES/packages/omarchy-channel")
  if [[ -z $CHANNEL ]]; then
    if ((DRY || YES)) || [[ ! -t 0 ]]; then
      echo "Omarchy kanalı: $current (değişmiyor; seçmek için --channel=stable|rc|edge)"
      return 0
    fi
    read -rp "Omarchy kanalı [stable/rc/edge] (şu an: $current${saved:+, eski makinede: $saved}; Enter = değiştirme): " CHANNEL
    [[ -z $CHANNEL ]] && return 0
  fi
  case $CHANNEL in
    stable|rc|edge) ;;
    *) echo "Bilinmeyen kanal: $CHANNEL (stable|rc|edge)" >&2; exit 2 ;;
  esac
  [[ $CHANNEL == "$current" ]] && { echo "Omarchy kanalı zaten $current."; return 0; }
  echo "→ Omarchy kanalı: $current → $CHANNEL"
  run omarchy-channel-set "$CHANNEL"
}

# --- Paketler (Linux) ------------------------------------------------------------
read_list() { sed -e 's/#.*//' -e 's/[[:space:]]//g' "$1" | grep -v '^$'; }

# macOS: packages/Brewfile (Mac'te ./update.sh üretir: brew bundle dump).
install_packages_macos() {
  command -v brew >/dev/null || { echo "Önce Homebrew kur: https://brew.sh" >&2; exit 1; }
  if [[ ! -f $DOTFILES/packages/Brewfile ]]; then
    echo "packages/Brewfile yok: Mac'te bir kez ./update.sh --commit çalıştır, liste oluşsun." >&2
    return 0
  fi
  # Biri kurulamazsa bundle diğerlerine devam eder, sonda özet verir.
  run brew bundle --file="$DOTFILES/packages/Brewfile" || fail "Brewfile'daki bazı paketler (yukarıya bak)"
}

install_packages() {
  [[ $OS == macos ]] && { install_packages_macos; return 0; }
  [[ $OS == linux ]] || return 0
  local repo=() aur=() missing=() p available
  available=$(pacman -Slq | sort -u)
  # Depoda artık olmayan bir paket bütün kurulumu durdurmasın: önce ayıkla.
  if ((BASIC)); then
    # Temel liste karışık: depoda olan pacman'e, olmayan AUR'a.
    echo "→ temel paketler (packages/basic.txt)"
    while read -r p; do
      if grep -qx -- "$p" <<<"$available"; then repo+=("$p"); else aur+=("$p"); fi
    done < <(read_list "$DOTFILES/packages/basic.txt")
  else
    while read -r p; do
      if grep -qx -- "$p" <<<"$available"; then repo+=("$p"); else missing+=("$p"); fi
    done < <(read_list "$DOTFILES/packages/pacman.txt")
    mapfile -t aur < <(read_list "$DOTFILES/packages/aur.txt")
  fi
  ((${#missing[@]})) && fail "depoda bulunamadı: ${missing[*]}"
  # --yes: --noconfirm çakışma sorusunda varsayılan "hayır"ı seçip bütün işlemi iptal eder;
  # --ask 4 çakışan paketin kaldırılmasını kabul eder (ör. vi → ex-vi-compat).
  local pacman_yes=() yay_yes=()
  ((YES)) && pacman_yes=(--noconfirm --ask 4)
  # Menüler kapatılır (yalnız cevaplanırsa yay soruyu yine ekrana basar).
  # --ask 4 burada da: ör. neovim-nightly-bin Omarchy'nin neovim'iyle çakışır, yoksa kurulum iptal olur.
  ((YES)) && yay_yes=(--noconfirm --ask 4 --cleanmenu=false --diffmenu=false --editmenu=false --removemake)
  ((${#repo[@]})) && run sudo pacman -S --needed "${pacman_yes[@]}" "${repo[@]}"
  if ((${#aur[@]})); then
    command -v yay >/dev/null || { echo "yay yok: AUR paketleri atlandı." >&2; return 0; }
    # Her paket ayrı: biri derlenemezse diğerleri yine kurulsun.
    # "checksum-atla" işaretli paketler (aur.txt'te yorum): kaynağı her gün değişen nightly -bin
    # paketleri. PKGBUILD'deki sağlama toplamı dünkü dosyanınki olduğu için doğrulama hep düşer.
    local skipsum
    skipsum=$(grep -hE '^[^#].*#.*checksum-atla' "$DOTFILES/packages/aur.txt" | sed 's/[[:space:]]*#.*//')
    for p in "${aur[@]}"; do
      pacman -Qq "$p" >/dev/null 2>&1 && continue
      local extra=()
      grep -qx -- "$p" <<<"$skipsum" && extra=(--mflags --skipchecksums)
      run yay -S --needed "${yay_yes[@]}" "${extra[@]}" "$p" || fail "AUR paketi $p (yay çıktısı yukarıda; çoğu zaman paketin AUR tarifi bozuk)"
    done
  fi
  echo "Donanıma özel paketler kurulmadı, gerekirse bak: packages/hardware.txt"
}

clone_repo() {
  local url=$1 dir=$2
  [[ -d $dir/.git ]] && { echo "  var: ${dir/#$HOME/\~}"; return 0; }
  if [[ -e $dir ]]; then
    echo "  yedek: ${dir/#$HOME/\~} → $backup_root/"
    run mkdir -p "$backup_root"
    run mv -- "$dir" "$backup_root/"
  fi
  run git clone "$url" "$dir"
}

install_extras() {
  local url
  echo "→ repolar"
  clone_repo "$NVIM_REPO" "$HOME/.config/nvim"
  [[ $OS == linux ]] || return 0 # aşağısı Omarchy'ye özel; kanata'nın macOS kurulumu yok
  clone_repo "$KANATA_REPO" "$KANATA_DIR"
  echo "→ Omarchy eklentileri (açık olanlar omarchy paketindeki shell.json'da)"
  while read -r url; do
    [[ -d $HOME/.config/omarchy/plugins && -n $(grep -rlsF "$url" "$HOME"/.config/omarchy/plugins/*/.git/config) ]] && continue
    run omarchy-plugin-add "$url" --yes || fail "Omarchy eklentisi $url"
  done < <(read_list "$DOTFILES/packages/omarchy-plugins.txt")
  # omarchy-theme-install her temayı kurunca uygular da; döngüde hepsi sırayla uygulanmasın
  # diye klasör adı onun kuralıyla (omarchy-/-theme atılır, küçük harf) elle klonlanır.
  echo "→ Omarchy temaları (uygulanmaz, Omarchy menüsünden seç)"
  local name
  while read -r url; do
    name=$(basename -- "$url" .git | sed -E 's/^omarchy-//; s/-theme$//' | tr '[:upper:]' '[:lower:]')
    [[ -d $HOME/.config/omarchy/themes/$name ]] && continue
    run git clone -- "$url" "$HOME/.config/omarchy/themes/$name" || fail "Omarchy teması $url"
  done < <(read_list "$DOTFILES/packages/omarchy-themes.txt")
}

install_kanata() {
  [[ $OS == linux ]] || return 0
  clone_repo "$KANATA_REPO" "$KANATA_DIR"
  echo "→ kanata (system servisi, sudo)"
  run "$KANATA_DIR/linux/install.sh" || fail "kanata servisi"
}

# --- Login shell ---------------------------------------------------------------
set_login_shell() {
  local fish current
  fish=$(command -v fish || true)
  [[ -z $fish && $DRY == 1 ]] && fish=$([[ $OS == macos ]] && echo /opt/homebrew/bin/fish || echo /usr/bin/fish)
  [[ -n $fish ]] || { echo "fish bulunamadı; login shell değişmedi." >&2; return; }
  if [[ $OS == macos ]]; then
    current=$(dscl . -read "/Users/$USER" UserShell | awk '{print $2}')
  else
    current=$(getent passwd "$USER" | cut -d: -f7)
  fi
  [[ $current == "$fish" ]] && { echo "Login shell zaten fish."; return; }
  grep -qx "$fish" /etc/shells || run sudo sh -c "echo '$fish' >> /etc/shells"
  echo "Login shell: $current → $fish (etkisi bir sonraki girişte)"
  if [[ $OS == linux ]]; then
    run sudo chsh -s "$fish" "$USER" || fail "login shell fish yapılamadı"
  else
    run chsh -s "$fish" || fail "login shell fish yapılamadı"
  fi
}

if ((CHECK)); then
  for package in "${PACKAGES[@]}"; do check_package "$package"; done
  exit 0
fi

# Kurulamayan şeyler kurulumu durdurmaz; sonda tek listede gösterilir.
FAILED=()
fail() { FAILED+=("$*"); echo "UYARI: $*" >&2; }

# sudo şifresi başta bir kez sorulur; kurulum boyunca arka planda tazelenir, bitince bırakılır.
# (yay/pacman uzun derlemelerde sudo zaman aşımına düşüp yeniden şifre istemesin.)
if [[ $OS == linux ]] && ((!DRY)) && ((PKGS || SYSTEM || ${#SELECTED[@]} == 0)); then
  echo "sudo şifresi bir kez sorulacak; kurulum boyunca bir daha sorulmaz."
  sudo -v
  ( while sleep 50; do sudo -n -v 2>/dev/null || exit; kill -0 $$ 2>/dev/null || exit; done ) &
  SUDO_KEEPALIVE=$!
  trap 'kill $SUDO_KEEPALIVE 2>/dev/null; sudo -k' EXIT
fi

((PKGS)) && { choose_channel; install_packages; }
((${#SELECTED[@]} || ADOPT)) || install_tools
for package in "${PACKAGES[@]}"; do
  stow_package "$package"
done
((EXTRAS)) && install_extras
if ((SYSTEM)) && [[ $OS == linux ]]; then
  for package in "${SYSTEM_PACKAGES[@]}"; do
    stow_system_package "$package"
  done
  install_kanata
fi
if ((${#SELECTED[@]} == 0)) || [[ " ${SELECTED[*]} " == *" shell "* ]]; then
  link_bashrc
  set_login_shell
fi
[[ -d $backup_root ]] && echo "Çakışan dosyalar yedeklendi: $backup_root"
if ((${#FAILED[@]})); then
  echo
  echo "Bitti, ama şunlar kurulamadı (geri kalan her şey kuruldu):"
  printf '  - %s\n' "${FAILED[@]}"
else
  echo "Bitti, hatasız."
fi
