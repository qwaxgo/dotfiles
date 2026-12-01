<#
.SYNOPSIS
  Windows の更新（サプライチェーン対策で、公開から 7 日経ったものだけ）

.DESCRIPTION
    pwsh -File $HOME\.dotfiles\windows\update.ps1             # ふだん
    pwsh -File $HOME\.dotfiles\windows\update.ps1 -DryRun     # 何が更新されるかだけ
    pwsh -File $HOME\.dotfiles\windows\update.ps1 -Bump       # ロックも新しくする（自宅で。結果はコミットして push）

  ステップ（この順）: pull bump winget fonts kanata wezterm nvim
    pull    dotfiles を git pull（--ff-only。手元に変更があれば飛ばす）
    bump    -Bump のときだけ: scripts/cooldown.lua bump all（ロックとピンを 7 日前の版に。GitHub API）
    winget  windows/packages.psd1 のアプリを、新しい版を見てから 7 日経ったら更新（lib/winget.ps1）
    fonts   pins/releases.json の HackGen が入っている版と違えば入れ直す
    kanata  同じく kanata（入れているときだけ）
    wezterm プラグインを plugins-lock.json の版に
    nvim    LazyVim のプラグインを lazy-lock.json の版に（:Lazy update は使わない）
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [switch]$Bump,
    [string[]]$Only,
    [string[]]$Skip
)

$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) { throw 'PowerShell 7（pwsh）で実行する' }
foreach ($lib in 'common', 'winget', 'fonts', 'keyboard') {
    . (Join-Path $PSScriptRoot "lib\$lib.ps1")
}
Update-ProcessPath
$Only = @($Only | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$Skip = @($Skip | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$AllSteps = 'pull', 'bump', 'winget', 'fonts', 'kanata', 'wezterm', 'nvim'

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
    Write-Step 'winget: 新しい版を見てから 7 日経ったものだけ更新'
    $name = if ((Get-DotfilesProfile).profile -eq 'work') { 'Work' } else { 'Home' }
    $data = Import-PowerShellDataFile (Join-Path $script:Dotfiles 'windows\packages.psd1')
    # 任意のグループも、入っているものは更新する（入っていないものは何もしない）
    $ids = @(Get-PackageList $name $data.Optional)
    Update-WingetPackagesWithCooldown $ids -DryRun:$DryRun
    # starship の custom.winget（プロンプトの 📦）: 待っている更新の数
    $seen = Read-JsonFile $script:WingetSeen
    $waiting = if ($seen) { @($seen.Values | Where-Object { $_.Count -gt 0 }).Count } else { 0 }
    $cache = Join-Path $env:TEMP 'winget_updates'
    if ($waiting -gt 0) { Set-Content -LiteralPath $cache -Value $waiting } else { Remove-Item -LiteralPath $cache -ErrorAction SilentlyContinue }
}

function Step-Fonts {
    $pin = Get-ReleasePin 'hackgen'
    $have = Get-InstalledPin 'hackgen'
    if ($have -eq $pin.tag) { Write-Note "HackGen $have（そのまま）"; return }
    if (-not $have) {
        # 記録が無い（手で入れた・setup.ps1 より前から入っていた）: 入っていれば今の版として記録するだけ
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
    Write-Step 'wezterm: プラグインをロックの版に'
    if ($DryRun) { Invoke-Cooldown @('status'); return }
    Invoke-Cooldown @('apply-wezterm')
}

function Step-Nvim {
    if (-not (Test-Command nvim)) { return }
    Write-Step 'nvim: プラグインを lazy-lock.json の版に'
    if ($DryRun) { return }
    nvim --headless '+Lazy! restore' +qa
    if ($LASTEXITCODE -ne 0) { Write-Warn 'Lazy restore が失敗した: nvim を開いて :Lazy で確かめる' }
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
