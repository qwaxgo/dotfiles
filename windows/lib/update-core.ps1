<#
.SYNOPSIS
  Windows の更新の本体（直接は実行しない。入口は windows/update-home.ps1 と windows/update-work.ps1）

.DESCRIPTION
  サプライチェーン対策で、公開から 7 日経ったものだけ。入口が渡す -ProfileName と profile.json が食い違ったら止まる。

  ステップ（この順）: pull bump winget fonts kanata wezterm nvim vscode
    pull    dotfiles を git pull（--ff-only。手元に変更があれば飛ばす）
    bump    -Bump のときだけ（自宅だけ）: scripts/cooldown.lua bump all（ロックとピンを 7 日前の版に。GitHub API）
    winget  windows/packages-<home|work>.psd1 のアプリを、新しい版を見てから 7 日経ったら更新（lib/winget.ps1。
            職場は allow に winget-client があるときだけ）
    fonts   pins/releases.json の HackGen が入っている版と違えば入れ直す
    kanata  同じく kanata（入れているときだけ）
    wezterm 本体（nightly を初めて見てから 7 日経ったら。lib/wezterm.ps1）とプラグインを plugins-lock.json の版に
    nvim    LazyVim のプラグインを lazy-lock.json の版に（:Lazy update は使わない）
#>
[CmdletBinding()]
param(
    # 入口（update-home.ps1 / update-work.ps1）が渡す
    [ValidateSet('Home', 'Work')]
    [string]$ProfileName,
    [switch]$DryRun,
    [switch]$Bump,
    [string[]]$Only,
    [string[]]$Skip
)

$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) { throw 'PowerShell 7（pwsh）で実行する' }
if (-not $ProfileName) { throw '直接は実行しない: windows\update-home.ps1（自宅）か windows\update-work.ps1（職場）から' }
if ($ProfileName -eq 'Work' -and $Bump) { throw '職場では -Bump は使えない（ロックは自宅で新しくして push する）' }
foreach ($lib in 'common', 'winget', 'wezterm', 'fonts', 'keyboard', 'zed', 'vscode') {
    . (Join-Path $PSScriptRoot "$lib.ps1")
}
if (-not (Test-Path -LiteralPath $script:ProfileJson)) {
    throw "まだセットアップしていない（$script:ProfileJson が無い）: 先に windows\setup-$($ProfileName.ToLowerInvariant()).ps1"
}
$saved = (Get-DotfilesProfile).profile
if ($saved -ne $ProfileName.ToLowerInvariant()) {
    throw "この PC は「$saved」として設定してある。windows\update-$saved.ps1 を使う"
}
Update-ProcessPath
$Only = @($Only | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$Skip = @($Skip | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$AllSteps = 'pull', 'bump', 'winget', 'fonts', 'kanata', 'wezterm', 'nvim', 'vscode'

function Step-Pull {
    Write-Step 'pull: dotfiles'
    $dirty = git -C $script:Dotfiles status --porcelain
    if ($dirty) { Write-Warn '手元に変更があるので pull しない'; return }
    if ($DryRun) { git -C $script:Dotfiles fetch --quiet; git -C $script:Dotfiles log --oneline 'HEAD..@{u}'; return }
    git -C $script:Dotfiles pull --ff-only --quiet
    if ($LASTEXITCODE -ne 0) { Write-Warn 'pull できなかった（ブランチが分かれている？）' }
}

function Step-Bump {
    if (-not $Bump) { return }
    Write-Step 'bump: ロックとピンを 7 日前の版に'
    $a = @('bump', 'all')
    if ($DryRun) { $a += '--dry-run' }
    Invoke-Cooldown $a
    Write-Note '変わったファイルは git diff で見て、コミットして push（職場はそれを pull する）'
}

function Step-Winget {
    if (-not (Test-Allowed 'winget-client')) {
        # 7 日待ちの判定に Microsoft.WinGet.Client（PSGallery）が要る。職場は許可制
        Write-Note 'winget: 飛ばす（職場で winget-client の許可が無い。winget のアプリの更新は手で）'
        return
    }
    Write-Step 'winget: 新しい版を見てから 7 日経ったものだけ更新'
    $data = Get-PackageData $ProfileName
    # 任意のグループも、入っているものは更新する（入っていないものは何もしない）
    $optional = if ($data.ContainsKey('Optional')) { $data.Optional } else { @() }
    # -Installed: 要らなくなったもの（Unless）も、入っていれば更新は続ける
    $ids = @(Get-PackageList $ProfileName $optional -Installed)
    Update-WingetPackagesWithCooldown $ids -DryRun:$DryRun
    # starship の custom.winget（プロンプトの 📦）: 待っている更新の数
    $seen = Read-JsonFile $script:WingetSeen
    $waiting = if ($seen) { @($seen.Values | Where-Object { $_.Count -gt 0 }).Count } else { 0 }
    $cache = Join-Path $env:TEMP 'winget_updates'
    if ($waiting -gt 0) { Set-Content -LiteralPath $cache -Value $waiting } else { Remove-Item -LiteralPath $cache -ErrorAction SilentlyContinue }
}

function Step-Fonts {
    if (-not (Test-Allowed 'font')) {
        # 代わりの CaskaydiaCove（許可 nerdfont）は winget のフォントの置き場。ほかのアプリと同じく 7 日待ってから
        if (Test-Allowed 'nerdfont') { Update-WingetPackagesWithCooldown @($script:AltFontId) -DryRun:$DryRun -Source 'winget-font' }
        return
    }
    $pin = Get-ReleasePin 'hackgen'
    $have = Get-InstalledPin 'hackgen'
    if ($have -eq $pin.tag) { Write-Note "HackGen $have（そのまま）"; return }
    if (-not $have) {
        # 記録が無い（手で入れた・setup-*.ps1 より前から入っていた）: 入っていれば今の版として記録するだけ
        if (-not $DryRun) { Install-HackGen }
        return
    }
    Write-Step "fonts: HackGen $have -> $($pin.tag)"
    if (-not $DryRun) { Install-HackGen -Force }
}

function Step-Kanata {
    if (-not (Test-Path -LiteralPath $script:KanataExe)) { return }
    $pin = Get-ReleasePin 'kanata'
    $have = Get-InstalledPin 'kanata'
    if ($have -eq $pin.tag) { Write-Note "kanata $have（そのまま）"; return }
    Write-Step "kanata: $have -> $($pin.tag)"
    if (-not $DryRun) { Install-Kanata -Force }
}

function Step-WezTerm {
    if (-not (Test-Allowed 'wezterm')) { return }
    Write-Step 'wezterm: 本体（見てから 7 日経った nightly）とプラグイン（ロックの版）'
    Update-WezTermWithCooldown -DryRun:$DryRun
    if ($DryRun) { Invoke-Cooldown @('status'); return }
    Invoke-Cooldown @('apply-wezterm')
}

function Step-Nvim {
    if (-not (Test-LazyVimAllowed) -or -not (Test-Command nvim)) { return }
    Write-Step 'nvim: プラグインを lazy-lock.json の版に'
    if ($DryRun) { return }
    nvim --headless '+Lazy! restore' +qa
    if ($LASTEXITCODE -ne 0) { Write-Warn 'Lazy restore が失敗した: nvim を開いて :Lazy で確かめる' }
}

function Step-Vscode {
    if (-not (Test-Allowed 'vscode') -or -not (Get-CodeCli)) { return }
    Write-Step 'vscode: 拡張をピンの版に（pins/vscode-extensions.json）'
    if ($DryRun) { return }
    Install-VsCodeExtensions
}

$steps = if ($Only.Count) { $Only } else { $AllSteps | Where-Object { $Skip -notcontains $_ } }
foreach ($s in $steps) {
    $fn = 'Step-' + $s
    if (-not (Get-Command $fn -ErrorAction SilentlyContinue)) { throw "知らないステップ: $s（$($AllSteps -join ' ')）" }
    try {
        & $fn
    } catch {
        Write-Warn "$s で失敗: $($_.Exception.Message)"
        if ($Only.Count) { throw }
    }
}
Write-Step '終わり'
