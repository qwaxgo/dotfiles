# setup-*.ps1 と update-*.ps1 が使う共通の関数（PowerShell 7 で読み込む）
Set-StrictMode -Version 3.0

$script:Dotfiles = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$script:StateDir = Join-Path $env:LOCALAPPDATA 'dotfiles'
$script:ProfileJson = Join-Path $HOME '.config\dotfiles\profile.json'
$script:BackupDir = Join-Path $HOME (".dotfiles-backup\" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
$script:CooldownDays = 7

function Write-Step([string]$Message) { Write-Host "==> $Message" -ForegroundColor Blue }
function Write-Note([string]$Message) { Write-Host "  -> $Message" -ForegroundColor Green }
function Write-Warn([string]$Message) { Write-Host "!! $Message" -ForegroundColor Yellow }

function Test-Command([string]$Name) { [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# winget で入れた直後のアプリを、このプロセスからも見えるように
function Update-ProcessPath {
    $sep = [IO.Path]::PathSeparator
    $env:Path = @(
        $env:Path -split [Regex]::Escape($sep)
        [Environment]::GetEnvironmentVariable('Path', 'Machine') -split [Regex]::Escape($sep)
        [Environment]::GetEnvironmentVariable('Path', 'User') -split [Regex]::Escape($sep)
    ) | Where-Object { $_ } | Select-Object -Unique | Join-String -Separator $sep
}

function Read-JsonFile([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    Get-Content -LiteralPath $Path -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable
}

# JSON の日時（ConvertFrom-Json は ISO 8601 の文字列を DateTime にすることがある）を UTC の DateTime に
function ConvertTo-UtcDate($Value) {
    if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
    [datetime]::Parse([string]$Value, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind).ToUniversalTime()
}

function Write-JsonFile([string]$Path, $Data) {
    New-Item -ItemType Directory -Force -Path (Split-Path $Path) | Out-Null
    $json = $Data | ConvertTo-Json -Depth 64
    [IO.File]::WriteAllText($Path, $json + "`n", [Text.UTF8Encoding]::new($false))
}

# ---------------------------------------------------------------- プロファイル（自宅 / 職場）
# ~/.config/dotfiles/profile.json: { "profile": "home"|"work", "allow": ["powertoys", ...] }
# WezTerm（utils/platform.lua）と Linux のスクリプトも同じファイルを読む
function Get-DotfilesProfile {
    $p = Read-JsonFile $script:ProfileJson
    if (-not $p) { return @{ profile = 'home'; allow = @() } }
    if (-not $p.ContainsKey('allow')) { $p.allow = @() }
    $p
}

function Test-Allowed([string]$Name) {
    $p = Get-DotfilesProfile
    if ($p.profile -ne 'work') { return $true }
    return @($p.allow) -contains $Name
}

# Neovim は本体（nvim）の許可で入れ、LazyVim（lazyvim）の許可が無ければプラグインなしの設定になる
# （.config/nvim/init.lua が lua/vanilla を読む）。Linux の nvim_allowed / lazyvim_allowed と同じ
function Test-NvimAllowed { Test-Allowed 'nvim' }
function Test-LazyVimAllowed { (Test-Allowed 'nvim') -and (Test-Allowed 'lazyvim') }
# Zed: 自宅は入れる。職場は zed の許可があって、Neovim が使えないときだけ
function Test-ZedWanted {
    if ((Get-DotfilesProfile).profile -ne 'work') { return $true }
    (Test-Allowed 'zed') -and -not (Test-NvimAllowed)
}

# 目印のファイル（~/.config/dotfiles/<名前>）を置く・消す。Neovim の設定はこれを読む
function Set-Marker([string]$Name, [bool]$Present, [string]$Why) {
    $path = Join-Path $HOME ".config\dotfiles\$Name"
    if (-not $Present) { Remove-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue; return }
    New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
    Set-Content -LiteralPath $path -Value $Why -Encoding utf8
}

# Nerd Font のどちらか（HackGen の font か、代わりの CaskaydiaCove の nerdfont）の許可がある（Linux の nerd_font_allowed と同じ）
function Test-NerdFontAllowed { (Test-Allowed 'font') -or (Test-Allowed 'nerdfont') }

# ---------------------------------------------------------------- リンク
# ディレクトリはジャンクション（管理者も開発者モードも要らない）、ファイルはシンボリックリンク
# （開発者モードが要る。無ければコピーして警告）。既にあるもの（リンク以外）は ~/.dotfiles-backup に移す
function Set-Link([string]$Path, [string]$Target) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType) {
        $current = @($item.Target)[0]
        if ($current -and ((Resolve-Path -LiteralPath $current -ErrorAction SilentlyContinue).Path -eq (Resolve-Path -LiteralPath $Target).Path)) {
            Write-Note "$Path（リンク済み）"
            return
        }
        Remove-Item -LiteralPath $Path -Force -Recurse:$false
    } elseif ($item) {
        New-Item -ItemType Directory -Force -Path $script:BackupDir | Out-Null
        Move-Item -LiteralPath $Path -Destination (Join-Path $script:BackupDir $item.Name)
        Write-Note "$Path を $script:BackupDir に移した"
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $Path) | Out-Null
    if ((Get-Item -LiteralPath $Target).PSIsContainer) {
        New-Item -ItemType Junction -Path $Path -Target $Target | Out-Null
    } else {
        try {
            New-Item -ItemType SymbolicLink -Path $Path -Target $Target -ErrorAction Stop | Out-Null
        } catch {
            Copy-Item -LiteralPath $Target -Destination $Path
            Write-Warn "$Path はコピー（シンボリックリンクには開発者モードが要る）。変えたら setup-*.ps1 をもう一度"
            return
        }
    }
    Write-Note "$Path -> $Target"
}

# ---------------------------------------------------------------- ピン（pins/releases.json）
function Get-ReleasePin([string]$Tool) {
    $pins = Read-JsonFile (Join-Path $script:Dotfiles 'pins\releases.json')
    $pins.tools[$Tool]
}

# ピンの URL から落として sha256 を確かめる。合わなければ消して例外
function Get-PinnedAsset([string]$Tool, [string]$Asset, [string]$OutDir) {
    $pin = Get-ReleasePin $Tool
    $a = $pin.assets[$Asset]
    if (-not $a) { throw "pins/releases.json に $Tool の $Asset が無い" }
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $file = Join-Path $OutDir $a.name
    Invoke-WebRequest -Uri $a.url -OutFile $file -UseBasicParsing
    $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($hash -ne $a.sha256) {
        Remove-Item -LiteralPath $file -Force
        throw "$($a.name) の sha256 が違う（$hash、ピンは $($a.sha256)）"
    }
    Write-Note "$($a.name)（$($pin.tag)、sha256 一致）"
    $file
}

# 展開先は毎回新しい空のフォルダ（落としたものは信用しない）
function Expand-ToNewDir([string]$Zip) {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ("dotfiles-" + [guid]::NewGuid().ToString('N'))
    Expand-Archive -LiteralPath $Zip -DestinationPath $dir
    $dir
}

# 入れた版を覚えておく（update-*.ps1 がピンと比べる）
function Get-InstalledPin([string]$Tool) {
    $s = Read-JsonFile (Join-Path $script:StateDir 'installed.json')
    if ($s -and $s.ContainsKey($Tool)) { return $s[$Tool] }
    $null
}

function Set-InstalledPin([string]$Tool, [string]$Tag) {
    $path = Join-Path $script:StateDir 'installed.json'
    $s = Read-JsonFile $path
    if (-not $s) { $s = @{} }
    $s[$Tool] = $Tag
    Write-JsonFile $path $s
}

# nvim -l scripts/cooldown.lua ...（Neovim が無ければ飛ばす）
function Invoke-Cooldown([string[]]$Arguments) {
    if (-not (Test-Command nvim)) {
        Write-Warn "Neovim が無いので scripts/cooldown.lua $($Arguments -join ' ') を飛ばす"
        return
    }
    Push-Location $script:Dotfiles
    # nvim の出力は UTF-8。コンソールの既定（CP932）のままだと日本語が化ける
    $enc = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
        nvim -l scripts/cooldown.lua @Arguments
    } finally { [Console]::OutputEncoding = $enc; Pop-Location }
}
