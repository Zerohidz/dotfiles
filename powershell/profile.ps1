# Windows PowerShell kişisel komutları: shell/home/zerohidz/.config/shell/commands.sh'ın karşılığı.
# install.ps1 bu dosyayı PowerShell profiline tek satırla bağlar (dot-source). Kaldırmak için o satırı sil.
# Yalnız Windows'ta kurulu olan araçlar için tanım yapılır; olmayan araç sessizce atlanır.
# UTF-8 BOM'lu: Windows PowerShell 5.1 BOM'suz dosyayı ANSI okur.

function Test-Command($name) { [bool](Get-Command $name -CommandType Application -ErrorAction SilentlyContinue) }

$env:EDITOR = 'nvim'
$env:VISUAL = 'nvim'

# yazi: Windows'ta dosya türünü Git'in file.exe'si ile tanır (yazi belgesi).
$gitFile = Join-Path $env:ProgramFiles 'Git\usr\bin\file.exe'
if (-not $env:YAZI_FILE_ONE -and (Test-Path $gitFile)) { $env:YAZI_FILE_ONE = $gitFile }

# y: yazi'den q ile çıkınca son dizine geç (Q: geçmeden çık).
function y {
  $tmp = (New-TemporaryFile).FullName
  yazi @args --cwd-file="$tmp"
  $cwd = Get-Content -Path $tmp -Encoding UTF8 -ErrorAction SilentlyContinue
  if ($cwd -and $cwd -ne $PWD.Path -and (Test-Path -LiteralPath $cwd -PathType Container)) {
    Set-Location -LiteralPath (Resolve-Path -LiteralPath $cwd).Path
  }
  Remove-Item -Path $tmp -ErrorAction SilentlyContinue
}

# n: Neovide penceresi, nt: terminalde nvim.
function n { neovide --fork @args }
function nt { nvim @args }

# ls: başlıklı, ikonlu, renkli liste (eza). PowerShell'in kendi ls takma adı önce kaldırılır.
if (Test-Command eza) {
  Remove-Item Alias:ls -Force -ErrorAction SilentlyContinue
  function ls { eza --long --header --icons=always --color=always --group-directories-first '--time-style=+%d %b %H:%M' @args }
}

# codex npm ile .cmd/.ps1 olarak gelir; aynı adlı fonksiyon kendini çağırmasın diye yolu baştan alınır.
if (Test-Command codex) {
  $global:CodexPath = (Get-Command codex -CommandType Application | Select-Object -First 1).Source
  function codex { & $global:CodexPath --yolo @args }
}
if (Test-Command opencode) { function c { opencode @args } }

# cd: sık gidilen dizinleri hatırla, kısmi adla git (zoxide).
if (Test-Command zoxide) {
  Invoke-Expression (& { (zoxide init powershell --cmd cd | Out-String) })
}

# zsh'teki gibi: yukarı/aşağı ok yazılmış başlangıca göre geçmişte arar, Tab menü açar.
if (Get-Module -ListAvailable PSReadLine) {
  Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
  Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
  Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
}
