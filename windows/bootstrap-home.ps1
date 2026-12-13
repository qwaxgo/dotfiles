<#
.SYNOPSIS
  自宅のほかの Windows（ノート PC など）を、このリポジトリの設定にそろえる（Git → clone か pull → setup-home.ps1）

.DESCRIPTION
  何も入っていない Windows でも、前に setup したことのある PC でも同じように使える。何度実行してもよい。
  Windows PowerShell 5.1（最初から入っているもの）で動く。管理者は要らない（アプリによっては UAC の確認が出る）。
  手順書: docs/laptop.md

    # まだ clone していない PC（Windows PowerShell で 1 行）
    Set-ExecutionPolicy -Scope Process Bypass -Force; irm https://raw.githubusercontent.com/qwaxgo/dotfiles/master/windows/bootstrap-home.ps1 | iex
    # clone してある PC
    powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\bootstrap-home.ps1
    powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\bootstrap-home.ps1 -With creative,games

  -With の既定は creative（packages-home.psd1 の任意のグループ。games と hardware はこの PC の機器・遊び用なので既定では入れない）
#>
param(
    [string[]]$With = @('creative')
)
$ErrorActionPreference = 'Stop'
$repo = 'https://github.com/qwaxgo/dotfiles.git'
$dir = Join-Path $HOME '.dotfiles'

function Write-Boot([string]$Text) { Write-Host "==> $Text" -ForegroundColor Cyan }
function Update-BootPath {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}

# 1. Git（winget で。winget が無いときは Microsoft Store の「アプリ インストーラー」を更新する）
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw 'winget が無い: Microsoft Store で「アプリ インストーラー」を更新してから、もう一度'
    }
    Write-Boot 'Git を入れる'
    winget install --exact --id Git.Git --source winget --silent --accept-package-agreements --accept-source-agreements
    Update-BootPath
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'Git が入らなかった（上の winget の出力を確かめる）' }
}

# 2. dotfiles を最新に（手で変えたファイルがあれば止まる: 消さないため）
if (Test-Path -LiteralPath (Join-Path $dir '.git')) {
    Write-Boot "$dir を最新にする"
    $dirty = git -C $dir status --porcelain --untracked-files=no
    if ($dirty) {
        Write-Host $($dirty -join "`n")
        throw "$dir に未コミットの変更がある: 中身を確かめて（いらなければ git -C $dir stash）から、もう一度"
    }
    git -C $dir pull --ff-only
    if ($LASTEXITCODE -ne 0) { throw "git pull に失敗した（$dir のブランチが GitHub と分かれている）" }
} elseif (Test-Path -LiteralPath $dir) {
    throw "$dir が Git のフォルダでない: 名前を変えてから、もう一度"
} else {
    Write-Boot "$repo を $dir に clone する"
    git clone $repo $dir
    if ($LASTEXITCODE -ne 0) { throw 'git clone に失敗した' }
}

# 3. セットアップ本体（PowerShell 7 が無ければ入れて、続きは PowerShell 7 で）
Write-Boot "setup-home.ps1 -With $($With -join ',')"
& (Join-Path $dir 'windows\setup-home.ps1') -With $With
