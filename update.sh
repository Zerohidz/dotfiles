#!/usr/bin/env bash
# Bu makinedeki güncel durumu repoya yazar (install.sh'ın tersi). Linux/Omarchy ve macOS.
# macOS'ta paket listesi packages/Brewfile (brew bundle dump: formula, cask, tap, mas).
#
#   ./update.sh            # listeleri yenile, kopan bağları göster, farkı özetle
#   ./update.sh --commit   # + commit ve push
#
# Paket listeleri şöyle çıkar:
#   pacman.txt  = elle kurulan (pacman -Qqen: senin "kur" dediğin, bağımlılık değil) resmi depo paketleri
#   aur.txt     = elle kurulan yabancı paketler (pacman -Qqem: hiçbir depoda olmayan → AUR)
#   İkisinden de düşülenler: omarchy-* paketleri (kanal seçimiyle gelir), Omarchy'nin kendi listesi (/usr/share/omarchy/install/*.packages,
#   yeni makinede Omarchy kurulumu getiriyor) ve hardware.txt'tekiler (bu makineye özel, elle tutulur).
#   Bir paketi kaldırırsan sonraki çalıştırmada listeden de düşer.
set -euo pipefail

DOTFILES=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
P=$DOTFILES/packages
COMMIT=0
[[ ${1-} == --commit ]] && COMMIT=1
case $(uname -s) in
  Linux) OS=linux ;;
  Darwin) OS=macos ;;
  *) echo "Desteklenmeyen sistem (Windows için listeyi elle düzenle: packages/winget.txt)." >&2; exit 1 ;;
esac

update_macos() {
  command -v brew >/dev/null || { echo "Homebrew yok." >&2; exit 1; }
  # --no-vscode: VS Code eklentileri Brewfile'a girmesin (editör kendi senkronunu yapıyor).
  brew bundle dump --file="$P/Brewfile" --force --no-vscode
}

update_linux() {

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Düşülecekler: Omarchy'nin listesi + hardware.txt
{ cat /usr/share/omarchy/install/*.packages 2>/dev/null
  cat "$P/hardware.txt"
} | sed 's/#.*//' | tr -s ' \t' '\n' | grep -v '^$' | sort -u > "$tmp/skip"
# Omarchy'nin kendi paketleri (omarchy, omarchy-dev, omarchy-keyring, ...) Omarchy kurulumundan ve
# kanal seçiminden (install.sh --channel) gelir; listeye girerlerse kanalı ezerler.
not_omarchy() { grep -v '^omarchy\(-\|$\)' || true; }

# Başlık yorumlarını koru, gövdeyi yenile.
# "# sabit" ile biten satırlar bu makinede kurulu olmasa da listede kalır (ör. kanata-bin:
# burada binary ~/.local/bin'de, yeni makinede AUR'dan gelmeli).
write_list() { # dosya, kaynak
  { grep '^#' "$1" || true
    grep -E '^[^#].*#[[:space:]]*sabit' "$1" || true
    sort -u "$2" | comm -23 - "$tmp/skip" |
      grep -vxFf <(grep -E '^[^#].*#[[:space:]]*sabit' "$1" | sed 's/[[:space:]]*#.*//') || true
  } > "$tmp/out"
  mv "$tmp/out" "$1"
}
pacman -Qqen | not_omarchy > "$tmp/native"
pacman -Qqem | grep -v -- '-debug$' | not_omarchy > "$tmp/foreign" || true
write_list "$P/pacman.txt" "$tmp/native"
write_list "$P/aur.txt" "$tmp/foreign"

# Bu makinenin Omarchy kanalı: install.sh yeni makinede sorarken öneri olarak gösterir.
command -v omarchy-channel-current >/dev/null && omarchy-channel-current > "$P/omarchy-channel"

# Omarchy eklentileri ve indirilen temalar: git remote'larından.
remotes() { # klasör
  local d
  for d in "$1"/*/; do git -C "$d" remote get-url origin 2>/dev/null || true; done
}
{ grep '^#' "$P/omarchy-plugins.txt"; remotes "$HOME/.config/omarchy/plugins"; } > "$tmp/pl" && mv "$tmp/pl" "$P/omarchy-plugins.txt"
{ grep '^#' "$P/omarchy-themes.txt"; remotes "$HOME/.config/omarchy/themes"; } > "$tmp/th" && mv "$tmp/th" "$P/omarchy-themes.txt"

# git remote'u olmayan (elle yapılmış) tema repoda yoksa haber ver.
for d in "$HOME"/.config/omarchy/themes/*/; do
  n=$(basename "$d")
  git -C "$d" remote get-url origin >/dev/null 2>&1 && continue
  [[ -d $DOTFILES/omarchy/home/zerohidz/.config/omarchy/themes/$n ]] ||
    echo "Kendi teman repoda değil: $n → cp -r ~/.config/omarchy/themes/$n $DOTFILES/omarchy/home/zerohidz/.config/omarchy/themes/ && ./install.sh omarchy"
done

}

if [[ $OS == macos ]]; then update_macos; else update_linux; fi

# ~/.bashrc Omarchy'nin dosyası, repoda değil: oraya yazılan kişisel satır yeni makineye gitmez.
# Omarchy'nin kendi satırları ve linux.sh/commands.sh kaynak satırları dışındaki tanımları göster.
if [[ $OS == linux && -r $HOME/.bashrc ]]; then
  stray=$(grep -nE '^[[:space:]]*(alias|export|function|bind|source|\.)[[:space:]]|^[[:space:]]*[A-Za-z_][A-Za-z0-9_]*[[:space:]]*\(\)' "$HOME/.bashrc" |
    grep -vE 'OMARCHY_PATH|/etc/omarchy\.conf|\.config/shell/(linux|commands)\.sh' || true)
  if [[ -n $stray ]]; then
    echo "== ~/.bashrc'de repoda olmayan tanımlar (Linux'a özelse ~/.config/shell/linux.sh'a, ortaksa commands.sh'a taşı)"
    sed 's/^/  satır /' <<<"$stray"
  fi
fi

echo "== Kopan bağlar (programın yeniden yazdığı ayar dosyaları)"
"$DOTFILES/install.sh" --check

cd "$DOTFILES"
echo "== Repo farkı"
git add -A packages
git status --short
git diff --cached --stat -- packages | tail -1
if ! git diff --cached --quiet -- packages; then
  git diff --cached -U0 -- packages | grep -E '^[+-][^+-]' | sed 's/^+/  eklendi: /; s/^-/  çıktı:   /'
fi

if ((COMMIT)); then
  git add -A
  # Yanlışlıkla repoya düşen özel anahtar (ör. ~/.dotfiles içinde çalıştırılan ssh-keygen) gönderilmesin.
  leaked=$(git diff --cached --name-only -z | xargs -0 -r grep -l -- '-----BEGIN [A-Z ]*PRIVATE KEY-----' 2>/dev/null || true)
  if [[ -n $leaked ]]; then
    git reset -q
    echo "DURDU: özel anahtar içeren dosya commit'e girecekti, hiçbir şey commit edilmedi:" >&2
    sed 's/^/  /' <<<"$leaked" >&2
    echo "Dosyayı repodan çıkar (ör. ~/.ssh altına taşı) ve tekrar çalıştır." >&2
    exit 1
  fi
  git diff --cached --quiet && { echo "Commit edilecek değişiklik yok."; exit 0; }
  git commit -q -m "update: $(hostname) $(date +%F)"
  git pull --rebase -q && git push -q
  echo "Push edildi."
else
  echo "Uygunsa: ./update.sh --commit (kopan bağlar varsa önce ./install.sh --adopt <paket>)"
fi
