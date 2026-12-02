# Windows kurulumu: Linux/Mac'teki install.sh'ın karşılığı. Arch/AUR paketleri yerine winget.
#
#   powershell -ExecutionPolicy Bypass -File install.ps1            # hepsi
#   powershell -ExecutionPolicy Bypass -File install.ps1 -DryRun    # yalnız ne yapılacağını göster
#   ... install.ps1 -Only packages,font,links,nvim,kanata            # yalnız seçilen adımlar
#   ... install.ps1 -Setup temel|full                                 # paket seçimi; verilmezse sorar
#
# Adımlar:
#   packages  temel: packages/winget.txt (git, nvim, neovide, ripgrep, fd, fzf, yazi, zoxide, eza)
#             full:  + packages/winget-full.txt (zig, node, lazygit: nvim'in treesitter/LSP ihtiyaçları)
#   font      CaskaydiaMono Nerd Font (nvim/Neovide'ın fontu), yalnız bu kullanıcıya, yönetici gerekmez
#   links     Windows'ta da çalışan ayarlar (yazi, Neovide) symlink'lenir
#   nvim      github.com/Zerohidz/nvim → %LOCALAPPDATA%\nvim (ayrı repo, kendi geçmişi)
#   kanata    github.com/Zerohidz/kanata-setup → ~\dev\kanata-setup, Task Scheduler görevi,
#             config repodaki config.kbd'den okunur (git pull ile güncellenir)
#
# Symlink için Windows'ta Geliştirici Modu açık olmalı (Ayarlar → Sistem → Geliştiriciler için)
# ya da PowerShell yönetici olarak açılmalı. İkisi de yoksa dosya kopyalanır ve uyarı verilir.
# Bu dosya UTF-8 BOM'lu: Windows PowerShell 5.1 BOM'suz dosyayı ANSI okur, Türkçe karakterler bozulur.

param(
  [switch]$DryRun,
  [ValidateSet('temel', 'full')][string]$Setup,
  [string[]]$Only = @('packages', 'font', 'links', 'nvim', 'kanata')
)

$ErrorActionPreference = 'Stop'
$Dotfiles = $PSScriptRoot
$NvimRepo = 'git@github.com:Zerohidz/nvim.git'
$KanataRepo = 'git@github.com:Zerohidz/kanata-setup.git'
$KanataDir = Join-Path $HOME 'dev\kanata-setup'
$BackupRoot = Join-Path $HOME (".dotfiles-backup\" + (Get-Date -Format 'yyyyMMdd-HHmmss'))

# -Only "a,b" tek string olarak da gelebilir.
$Only = $Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }

function Step($name) { return $Only -contains $name }

function Run([scriptblock]$Action, [string]$Text) {
  if ($DryRun) { Write-Host "[dry-run] $Text" } else { & $Action }
}

function Read-List($path) {
  Get-Content $path | ForEach-Object { ($_ -replace '#.*', '').Trim() } | Where-Object { $_ }
}

# Var olan gerçek dosya/klasör silinmez, yedeğe taşınır.
function Backup-Path($path) {
  if (-not (Test-Path -LiteralPath $path)) { return }
  $dest = Join-Path $BackupRoot ((Resolve-Path -LiteralPath $path).Path -replace '^[A-Za-z]:\\', '')
  Write-Host "  yedek: $path -> $dest"
  $script:BackedUp = $true
  Run { New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null; Move-Item -LiteralPath $path $dest } "Move-Item $path $dest"
}

function Link-File($target, $source) {
  $item = Get-Item -LiteralPath $target -ErrorAction SilentlyContinue
  if ($item -and $item.LinkType -eq 'SymbolicLink' -and $item.Target -eq $source) { Write-Host "  var: $target"; return }
  if ($item -and $item.LinkType) { Run { Remove-Item -LiteralPath $target -Force } "Remove-Item $target" }
  elseif ($item) { Backup-Path $target }
  Run {
    New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
    try {
      New-Item -ItemType SymbolicLink -Path $target -Target $source | Out-Null
      Write-Host "  bağ: $target"
    } catch {
      Copy-Item -LiteralPath $source $target -Force
      Write-Warning "Symlink kurulamadı (Geliştirici Modu kapalı?), KOPYALANDI: $target. Repodaki değişiklik buraya kendiliğinden gelmez."
    }
  } "symlink $target -> $source"
}

function Clone-Repo($url, $dir) {
  if (Test-Path -LiteralPath (Join-Path $dir '.git')) { Write-Host "  var: $dir"; return }
  Backup-Path $dir
  Run { git clone $url $dir; if ($LASTEXITCODE) { throw "git clone başarısız: $url" } } "git clone $url $dir"
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
  throw "git yok. Önce: winget install --id Git.Git -e   (sonra yeni bir PowerShell aç)"
}

if (Step 'packages') {
  Write-Host '-> winget paketleri'
  if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { throw 'winget yok: Microsoft Store''dan "App Installer"ı kur.' }
  if (-not $Setup) {
    if ($DryRun -or -not [Environment]::UserInteractive) { $Setup = 'temel' }
    else {
      $answer = Read-Host 'Kurulum: [t]emel (git, nvim, neovide, ripgrep, fd, fzf, yazi, zoxide, eza) / [f]ull (+ zig, node, lazygit). Enter = temel'
      $Setup = if ($answer -match '^f') { 'full' } else { 'temel' }
    }
  }
  Write-Host "   kurulum: $Setup"
  $ids = @(Read-List (Join-Path $Dotfiles 'packages\winget.txt'))
  if ($Setup -eq 'full') { $ids += Read-List (Join-Path $Dotfiles 'packages\winget-full.txt') }
  foreach ($id in $ids) {
    # Biri kurulamazsa diğerleri devam etsin.
    Run {
      winget install --id $id -e --accept-package-agreements --accept-source-agreements --disable-interactivity
      if ($LASTEXITCODE -and $LASTEXITCODE -ne -1978335189) { Write-Warning "kurulamadı: $id (kod $LASTEXITCODE)" } # -1978335189: zaten kurulu
    } "winget install --id $id -e"
  }
}

if (Step 'font') {
  # nvim config'i Neovide'da "CaskaydiaMono Nerd Font" ister (Omarchy'nin fontu).
  Write-Host '-> font: CaskaydiaMono Nerd Font'
  $fontDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
  $regPath = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
  if (Get-ChildItem -Path $fontDir, "$env:WINDIR\Fonts" -Filter 'CaskaydiaMonoNerdFont*' -ErrorAction SilentlyContinue | Select-Object -First 1) {
    Write-Host '  var'
  } else {
    Run {
      $tmp = Join-Path $env:TEMP 'caskaydia-nerd'
      $zip = "$tmp.zip"
      Invoke-WebRequest -Uri 'https://github.com/ryanoasis/nerd-fonts/releases/latest/download/CascadiaMono.zip' -OutFile $zip
      Expand-Archive -Path $zip -DestinationPath $tmp -Force
      New-Item -ItemType Directory -Force -Path $fontDir | Out-Null
      # Propo (orantılı) aileye gerek yok: Nerd Font ve Nerd Font Mono yeter.
      foreach ($f in Get-ChildItem $tmp -Filter 'CaskaydiaMonoNerdFont*.ttf' | Where-Object { $_.Name -notlike '*Propo*' }) {
        $dest = Join-Path $fontDir $f.Name
        Copy-Item $f.FullName $dest -Force
        New-ItemProperty -Path $regPath -Name "$($f.BaseName) (TrueType)" -Value $dest -PropertyType String -Force | Out-Null
      }
      Remove-Item $zip, $tmp -Recurse -Force
      Write-Host '  kuruldu (açık programlar yeniden açılınca görür)'
    } 'nerd-fonts CascadiaMono.zip -> %LOCALAPPDATA%\Microsoft\Windows\Fonts (+ HKCU kaydı)'
  }
}

if (Step 'links') {
  # yazi Windows'ta %APPDATA%\yazi\config okur; yazi.toml'daki açıcılar zaten "for = windows" ayrımlı.
  Write-Host '-> yazi'
  $yaziSrc = Join-Path $Dotfiles 'yazi\home\zerohidz\.config\yazi'
  foreach ($f in 'yazi.toml', 'keymap.toml') {
    Link-File (Join-Path $env:APPDATA "yazi\config\$f") (Join-Path $yaziSrc $f)
  }
  Write-Host '-> neovide'
  Link-File (Join-Path $env:APPDATA 'neovide\config.toml') (Join-Path $Dotfiles 'neovide\home\zerohidz\.config\neovide\config.toml')
}

if (Step 'nvim') {
  Write-Host '-> nvim'
  Clone-Repo $NvimRepo (Join-Path $env:LOCALAPPDATA 'nvim')
}

if (Step 'kanata') {
  Write-Host '-> kanata'
  Clone-Repo $KanataRepo $KanataDir
  $script = Join-Path $KanataDir 'windows\install-kanata.ps1'
  Run { & $script -LinkConfig } "$script -LinkConfig"
}

if ($script:BackedUp) { Write-Host "Çakışan dosyalar yedeklendi: $BackupRoot" }
Write-Host 'Bitti. nvim ilk açılışta eklentilerini kurar (lazy.nvim).'
