<#
.SYNOPSIS
  Windows のセットアップ（PowerShell 7・Windows Terminal・WezTerm・Neovim・winget のアプリ・フォント・キー配置）

.DESCRIPTION
  まっさらな Windows でも動くように、Windows PowerShell 5.1 で始めて、PowerShell 7 を入れてから続きを 7 で実行する。
  何度実行してもよい（済んでいるものは飛ばす）。管理者は要らない（-Only capslock-admin だけ管理者）。

    git clone https://github.com/qwaxgo/dotfiles.git $HOME\.dotfiles
    powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup.ps1                 # 自宅
    powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup.ps1 -Work           # 職場
    pwsh -File $HOME\.dotfiles\windows\setup.ps1 -Work -Allow powertoys,kanata,wezterm,nvim     # 許可が出たら
    pwsh -File $HOME\.dotfiles\windows\setup.ps1 -With creative,games                           # 任意のアプリも
    pwsh -File $HOME\.dotfiles\windows\setup.ps1 -Only terminal,pwsh                            # 一部だけ

  ステップ（この順）: profile packages fonts links pwsh terminal shortcuts powertoys capslock wezterm nvim wsl
  更新は windows/update.ps1（7 日待ってから）。キーの一覧: docs/keybindings.md
#>
[CmdletBinding()]
param(
    # 職場の設定にする（~/.config/dotfiles/profile.json に書く。次からは省略してよい）
    [switch]$Work,
    # 自宅に戻す（$HOME と同じ名前は使えないので Personal）
    [switch]$Personal,
    # 職場で使ってよいもの: powertoys kanata wezterm nvim lazygit（docs/work-fallbacks.md）
    [string[]]$Allow,
    # 任意のアプリのグループ: creative games hardware（windows/packages.psd1）
    [string[]]$With,
    [string[]]$Only,
    [string[]]$Skip
)

$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------- PowerShell 7 で実行し直す（ここは 5.1 でも読める書き方）
if ($PSVersionTable.PSVersion.Major -lt 7) {
    $pwsh = Get-Command pwsh.exe -ErrorAction SilentlyContinue
    if (-not $pwsh) {
        if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
            throw 'winget が無い: Microsoft Store で「アプリ インストーラー」を入れてから、もう一度'
        }
        Write-Host '==> PowerShell 7 を入れる' -ForegroundColor Blue
        winget install --exact --id Microsoft.PowerShell --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity
        $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
        $pwsh = Get-Command pwsh.exe -ErrorAction SilentlyContinue
        if (-not $pwsh) {
            $candidate = Join-Path $env:ProgramFiles 'PowerShell\7\pwsh.exe'
            if (Test-Path $candidate) { $pwsh = Get-Item $candidate } else { throw 'PowerShell 7 が見つからない' }
        }
    }
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath)
    if ($Work) { $argList += '-Work' }
    if ($Personal) { $argList += '-Personal' }
    foreach ($pair in @(@('-Allow', $Allow), @('-With', $With), @('-Only', $Only), @('-Skip', $Skip))) {
        if ($pair[1]) { $argList += $pair[0]; $argList += ($pair[1] -join ',') }
    }
    $exe = if ($pwsh.Source) { $pwsh.Source } else { $pwsh.FullName }
    & $exe @argList
    exit $LASTEXITCODE
}

# ---------------------------------------------------------------- ここから PowerShell 7
foreach ($lib in 'common', 'winget', 'fonts', 'terminal', 'keyboard') {
    . (Join-Path $PSScriptRoot "lib\$lib.ps1")
}
# 前のステップや winget で入れたアプリ（Neovim など）を、このプロセスからも見えるように
Update-ProcessPath
# 5.1 から渡ると "a,b" の 1 つの文字列になる
$Allow = @($Allow | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$With = @($With | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$Only = @($Only | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$Skip = @($Skip | ForEach-Object { $_ -split ',' } | Where-Object { $_ })

$AllSteps = 'profile', 'packages', 'fonts', 'links', 'pwsh', 'terminal', 'shortcuts', 'powertoys', 'capslock', 'wezterm', 'nvim', 'wsl'

function Step-Profile {
    Write-Step 'profile: 自宅 / 職場（~/.config/dotfiles/profile.json）'
    $p = Get-DotfilesProfile
    if ($Work) { $p.profile = 'work' }
    if ($Personal) { $p.profile = 'home'; $p.allow = @() }
    if ($Allow.Count) { $p.allow = @(@($p.allow) + $Allow | Select-Object -Unique) }
    Write-JsonFile $script:ProfileJson $p
    $allowText = if ($p.profile -eq 'work') { "（使ってよいもの: $(@($p.allow) -join ', ')）" } else { '' }
    Write-Note "$($p.profile)$allowText"
}

function Step-Packages {
    Write-Step 'packages: winget のアプリ（windows/packages.psd1）'
    $name = if ((Get-DotfilesProfile).profile -eq 'work') { 'Work' } else { 'Home' }
    Install-WingetPackages @(Get-PackageList $name $With)
}

function Step-Fonts {
    Write-Step 'fonts: HackGen Console NF'
    Install-HackGen
}

function Step-Links {
    Write-Step 'links: 設定のフォルダを dotfiles に向ける'
    Set-Link (Join-Path $HOME '.config\wezterm') (Join-Path $script:Dotfiles '.config\wezterm')
    Set-Link (Join-Path $env:LOCALAPPDATA 'nvim') (Join-Path $script:Dotfiles '.config\nvim')
}

function Step-Pwsh {
    Write-Step 'pwsh: プロファイル（$PROFILE から windows/profile.ps1 を読む）'
    $policy = Get-ExecutionPolicy -Scope CurrentUser
    if ($policy -in 'Undefined', 'Restricted', 'AllSigned') {
        # このスクリプトは -ExecutionPolicy Bypass（Process）で動いているので、CurrentUser を変えると
        # 「より狭い範囲の設定が優先される」という例外が出る。設定自体はされているので、結果で判断する
        try { Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force -ErrorAction Stop } catch { $err = $_ }
        if ((Get-ExecutionPolicy -Scope CurrentUser) -eq 'RemoteSigned') {
            Write-Note '実行ポリシー: RemoteSigned（自分のユーザーだけ）'
        } else {
            Write-Warn "実行ポリシーを変えられない（会社の設定など）: $($err.Exception.Message)"
        }
    }
    $target = $PROFILE.CurrentUserCurrentHost
    # 行末にコメントを付けない（{ ... } が 1 行なので、# の後ろの } まで消える）
    $line = '. (Join-Path $HOME ''.dotfiles\windows\profile.ps1'')'
    $stub = "# dotfiles（windows/setup.ps1 が書いた。中身は ~/.dotfiles/windows/profile.ps1）`n" +
        "if (Test-Path (Join-Path `$HOME '.dotfiles\windows\profile.ps1')) { $line }`n"
    if (Test-Path -LiteralPath $target) {
        $current = Get-Content -LiteralPath $target -Raw
        if ($current -eq $stub) { Write-Note "$target（済み）"; return }
        # 前に setup.ps1 が書いたもの（古い版）は退避せずに書き直す
        if ($current -notmatch '^﻿?# dotfiles（windows/setup\.ps1 が書いた') {
            New-Item -ItemType Directory -Force -Path $script:BackupDir | Out-Null
            Copy-Item -LiteralPath $target -Destination (Join-Path $script:BackupDir 'Microsoft.PowerShell_profile.ps1')
            Write-Note "前のプロファイルは $script:BackupDir に"
        }
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
    [IO.File]::WriteAllText($target, $stub, [Text.UTF8Encoding]::new($true))
    Write-Note $target
}

function Step-Terminal {
    Write-Step 'terminal: Windows Terminal（windows/terminal/dotfiles.json）'
    Set-WindowsTerminalSettings
}

function Step-Shortcuts {
    if (-not (Test-Allowed 'wezterm')) { Write-Note 'shortcuts: 飛ばす（wezterm の許可が無い）'; return }
    Write-Step 'shortcuts: WezTerm の起動先をスタートメニューに（PowerToys Run・コマンド パレットからも）'
    Set-WezTermShortcuts
}

function Step-PowerToys {
    if (-not (Test-Allowed 'powertoys')) { Write-Note 'powertoys: 飛ばす（許可が無い）'; return }
    Write-Step 'powertoys: キーの兼ね合い'
    Set-PowerToysSettings
}

function Step-CapsLock {
    Write-Step 'capslock: 単独で Esc / 押したままで Ctrl'
    Set-CapsLock
}

function Step-CapsLockAdmin {
    Write-Step 'capslock-admin: Scancode Map（CapsLock → Ctrl）'
    Set-ScancodeCapsLock
}

function Step-WezTerm {
    if (-not (Test-Allowed 'wezterm')) { Write-Note 'wezterm: 飛ばす（許可が無い）'; return }
    Write-Step 'wezterm: プラグインをロックの版に（.config/wezterm/plugins-lock.json）'
    Invoke-Cooldown @('apply-wezterm')
    # harbor（セッションの保存）が使うフォルダ（WezTerm の中からは作れないことがあった）
    New-Item -ItemType Directory -Force -Path (Join-Path $env:LOCALAPPDATA 'wezterm\harbor\sessions') | Out-Null
}

function Step-Nvim {
    if (-not (Test-Command nvim)) { Write-Note 'nvim: 飛ばす（Neovim が無い）'; return }
    Write-Step 'nvim: LazyVim のプラグインを lazy-lock.json の版で入れる'
    nvim --headless '+Lazy! restore' +qa
    if ($LASTEXITCODE -ne 0) { Write-Warn 'プラグインの導入が終わらなかった: nvim を一度開けば続きが入る' }
}

function Step-Wsl {
    Write-Step 'wsl: Linux 側'
    $distros = @(Get-WslDistros)
    if (-not $distros.Count) {
        $d = if ((Get-DotfilesProfile).profile -eq 'work') { 'Ubuntu-24.04' } else { 'FedoraLinux-<版>' }
        Write-Note "WSL のディストリビューションが無い。入れるには: wsl --install -d $d（名前は wsl --list --online。再起動が要ることがある）"
    } else {
        Write-Note "WSL: $($distros -join ', ')"
    }
    Write-Note 'Linux 側の設定は、WSL の中で: git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles && ~/.dotfiles/linux/install.sh'
}

$steps = if ($Only.Count) { $Only } else { $AllSteps | Where-Object { $Skip -notcontains $_ } }
foreach ($s in $steps) {
    $fn = switch ($s) {
        'capslock-admin' { 'Step-CapsLockAdmin' }
        default { 'Step-' + (Get-Culture).TextInfo.ToTitleCase($s) }
    }
    if (-not (Get-Command $fn -ErrorAction SilentlyContinue)) { throw "知らないステップ: $s（$($AllSteps -join ' ') capslock-admin）" }
    try {
        & $fn
    } catch {
        Write-Warn "$s で失敗: $($_.Exception.Message)"
        if ($Only.Count) { throw }
    }
}
Write-Step '終わり。開いている端末は開き直す'
