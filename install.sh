#!/usr/bin/env bash
# Kurulum: dotfiles paketlerini $HOME'a stow'lar, eksik araçları kurar, fish'i login shell yapar.
# macOS (Homebrew) ve Linux (Arch/Omarchy) için aynı komut:
#
#   ./install.sh              # paketler + araçlar + login shell
#   ./install.sh -n           # yalnız ne yapılacağını göster
#   ./install.sh shell kitty  # yalnız adı verilen paketler
#   ./install.sh --system     # Linux: /etc altındaki paketleri (iwd, keyd) de sudo ile kur
#
# Çakışan gerçek dosyalar silinmez: ~/.dotfiles-backup/<zaman>/ altına taşınır.
set -euo pipefail

DOTFILES=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DRY=0
SYSTEM=0
SELECTED=()
for arg in "$@"; do
  case $arg in
    -n|--dry-run) DRY=1 ;;
    --system) SYSTEM=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    -*) echo "Bilinmeyen seçenek: $arg" >&2; exit 2 ;;
    *) SELECTED+=("$arg") ;;
  esac
done

case $(uname -s) in
  Darwin) OS=macos ;;
  Linux) OS=linux ;;
  *) echo "Desteklenmeyen sistem: $(uname -s)" >&2; exit 1 ;;
esac

# Paketler: <paket>/home/zerohidz/<$HOME'a göre yol>. "zerohidz" kullanıcı adı değil, staging kökü.
COMMON=(shell kitty tmux yazi chawan)
LINUX_ONLY=(hypr)
SYSTEM_PACKAGES=(iwd keyd) # <paket>/etc/..., hedef /

# hypr: bindings.conf Lua öncesinden kalma, Omarchy artık bindings.lua okuyor.
declare -A IGNORE=([hypr]='bindings\.conf')
# shell: ~/.config/fish katlanırsa fish_variables ve conf.d repoya yazılır; dosya dosya bağla.
declare -A NO_FOLDING=([shell]=1)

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
      ;;
  esac
  # w: Vikipedi özeti (npm paketi). Omarchy'de global npm paketlerini mise tutar.
  if ! command -v wikit >/dev/null; then
    if [[ $OS == linux ]] && command -v mise >/dev/null; then
      # mise az indirilen paketleri reddeder (wikit ~90/hafta); onay vermek kullanıcının kararı.
      run mise use -g npm:wikit ||
        echo "wikit kurulmadı: mise düşük indirme sayısı yüzünden reddetti. Paketi inceleyip onaylıyorsan: mise use -g npm:wikit (allow_low_downloads)" >&2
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
  local line='[[ -r "$HOME/.config/shell/commands.sh" ]] && source "$HOME/.config/shell/commands.sh"'
  [[ $OS == linux ]] || return 0
  grep -qF '.config/shell/commands.sh' "$HOME/.bashrc" 2>/dev/null && return 0
  echo "  ~/.bashrc: ortak komutlar ekleniyor"
  ((DRY)) && return 0
  printf '\n# Mac ile ortak kişisel komutlar (~/.dotfiles/shell). Fish de bunları buradan alır.\n%s\n' "$line" >> "$HOME/.bashrc"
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

stow_package() {
  local package=$1 args=(--dir="$DOTFILES/$package/home" --target="$HOME" --restow)
  [[ -d $DOTFILES/$package/home/zerohidz ]] || { echo "Paket yok, atlandı: $package" >&2; return; }
  [[ -n ${IGNORE[$package]-} ]] && args+=(--ignore="${IGNORE[$package]}")
  [[ -n ${NO_FOLDING[$package]-} ]] && args+=(--no-folding)
  echo "→ $package"
  backup_conflicts "$package"
  run stow "${args[@]}" zerohidz
}

stow_system_package() {
  local package=$1
  [[ -d $DOTFILES/$package/etc ]] || return
  echo "→ $package (/etc, sudo)"
  run sudo stow --dir="$DOTFILES" --target=/ --restow "$package"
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
  echo "Login shell: $current → $fish (şifre sorabilir; etkisi bir sonraki girişte)"
  run chsh -s "$fish"
}

install_tools
for package in "${PACKAGES[@]}"; do
  stow_package "$package"
done
if ((SYSTEM)) && [[ $OS == linux ]]; then
  for package in "${SYSTEM_PACKAGES[@]}"; do
    stow_system_package "$package"
  done
fi
if ((${#SELECTED[@]} == 0)) || [[ " ${SELECTED[*]} " == *" shell "* ]]; then
  link_bashrc
  set_login_shell
fi
[[ -d $backup_root ]] && echo "Çakışan dosyalar yedeklendi: $backup_root"
echo "Bitti."
