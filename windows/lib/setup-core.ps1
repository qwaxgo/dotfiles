<#
.SYNOPSIS
  Windows のセットアップの本体（直接は実行しない。入口は windows/setup-home.ps1 と windows/setup-work.ps1）

.DESCRIPTION
  入口を職場と自宅で分けているのは、取り違えの事故を防ぐため（職場で自宅のアプリを入れない）。入口が渡す
  -ProfileName と ~/.config/dotfiles/profile.json が食い違ったら止まる。一覧も別のファイル（packages-home.psd1 /
  packages-work.psd1）で、職場は自宅の一覧を読まない。

  まっさらな Windows でも動くように、Windows PowerShell 5.1 で始めて、PowerShell 7 を入れてから続きを 7 で実行する。
  何度実行してもよい（済んでいるものは飛ばす）。管理者は要らない（-Only capslock-admin だけ管理者）。

  ステップ（この順）: profile packages fonts links pwsh terminal shortcuts ssh powertoys capslock wezterm nvim vscode zed cheatsheet wsl
#>
[CmdletBinding()]
param(
    # 入口（setup-home.ps1 / setup-work.ps1）が渡す
    [ValidateSet('Home', 'Work')]
    [string]$ProfileName,
    # 職場だけ: 使ってよいもの（項目は allow.json。docs/work-fallbacks.md）
    [string[]]$Allow,
    # 自宅だけ: 任意のアプリのグループ creative games hardware（windows/packages-home.psd1）
    [string[]]$With,
    [string[]]$Only,
    [string[]]$Skip,
    # 職場で、許可（allow）の表を聞かない（今の profile.json のまま）
    [switch]$NoWizard
)

$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------- 入口とプロファイル（5.1 でも読める書き方）
if (-not $ProfileName) { throw '直接は実行しない: windows\setup-home.ps1（自宅）か windows\setup-work.ps1（職場）から' }
if ($ProfileName -eq 'Work' -and $With) { throw '職場では -With は使えない（任意のアプリは自宅だけ）' }
if ($ProfileName -eq 'Home' -and ($Allow -or $NoWizard)) { throw '自宅では -Allow・-NoWizard は使えない（職場だけ）' }
$profileJson = Join-Path $HOME '.config\dotfiles\profile.json'
if (Test-Path -LiteralPath $profileJson) {
    $saved = (Get-Content -LiteralPath $profileJson -Raw -Encoding UTF8 | ConvertFrom-Json).profile
    if ($saved -and $saved -ne $ProfileName.ToLowerInvariant()) {
        throw ("この PC は「$saved」として設定してある（$profileJson）。windows\setup-$saved.ps1 を使う。" +
            '本当に切り替えるときだけ、そのファイルを消してから')
    }
}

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
    $argList += '-ProfileName'; $argList += $ProfileName
    if ($NoWizard) { $argList += '-NoWizard' }
    foreach ($pair in @(@('-Allow', $Allow), @('-With', $With), @('-Only', $Only), @('-Skip', $Skip))) {
        if ($pair[1]) { $argList += $pair[0]; $argList += ($pair[1] -join ',') }
    }
    $exe = if ($pwsh.Source) { $pwsh.Source } else { $pwsh.FullName }
    & $exe @argList
    exit $LASTEXITCODE
}

# ---------------------------------------------------------------- ここから PowerShell 7
# DOTFILES_LOG があれば出力をそこにも書く（windows/sandbox/bootstrap.ps1 が使う。パイプすると winget が落ちることがあるため）
if ($env:DOTFILES_LOG) { Start-Transcript -LiteralPath $env:DOTFILES_LOG -Append | Out-Null }
foreach ($lib in 'common', 'winget', 'wezterm', 'fonts', 'terminal', 'keyboard', 'ssh', 'zed', 'vscode') {
    . (Join-Path $PSScriptRoot "$lib.ps1")
}
# 前のステップや winget で入れたアプリ（Neovim など）を、このプロセスからも見えるように
Update-ProcessPath
# 5.1 から渡ると "a,b" の 1 つの文字列になる
$Allow = @($Allow | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$With = @($With | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$Only = @($Only | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$Skip = @($Skip | ForEach-Object { $_ -split ',' } | Where-Object { $_ })

$AllSteps = 'profile', 'packages', 'fonts', 'links', 'pwsh', 'terminal', 'shortcuts', 'ssh', 'powertoys', 'capslock', 'wezterm', 'nvim', 'vscode', 'zed', 'cheatsheet', 'wsl'

# 職場: 許可（allow）の表を 1 つずつ聞く（allow.json の順）。Enter は今のまま
function Read-AllowSheet([string[]]$Current) {
    $items = (Get-Content -LiteralPath (Join-Path $script:Dotfiles 'allow.json') -Raw -Encoding utf8 | ConvertFrom-Json).items
    Write-Host ''
    Write-Host '  職場で許可が出たもの（申請の結果）を答える。y = 許可あり / n = 無し / Enter = 今のまま' -ForegroundColor Cyan
    Write-Host '  （あとで変えるときは、もう一度 setup-work.ps1 を実行する。聞かずに済ませるなら -NoWizard か -Allow）' -ForegroundColor DarkGray
    $result = [Collections.Generic.List[string]]::new()
    foreach ($it in $items) {
        $now = $Current -contains $it.name
        $mark = if ($now) { 'Y/n' } else { 'y/N' }
        while ($true) {
            $a = (Read-Host ("  {0,-10} {1} [{2}]" -f $it.name, $it.label, $mark)).Trim().ToLowerInvariant()
            if ($a -eq '') { $yes = $now; break }
            if ($a -in 'y', 'yes') { $yes = $true; break }
            if ($a -in 'n', 'no') { $yes = $false; break }
        }
        if ($yes) { $result.Add($it.name) }
    }
    # 表に無い名前（手で書いたもの）は残す
    foreach ($c in $Current) { if ($items.name -notcontains $c -and -not $result.Contains($c)) { $result.Add($c) } }
    $result
}

function Step-Profile {
    Write-Step 'profile: 自宅 / 職場（~/.config/dotfiles/profile.json）'
    $p = Get-DotfilesProfile
    $p.profile = $ProfileName.ToLowerInvariant()
    if ($ProfileName -eq 'Home') {
        $p.allow = @()
    } elseif ($Allow.Count) {
        $p.allow = @(@($p.allow) + $Allow | Select-Object -Unique)
    } elseif ($p.profile -eq 'work' -and -not $NoWizard -and -not [Console]::IsInputRedirected) {
        $p.allow = @(Read-AllowSheet @($p.allow))
    }
    Write-JsonFile $script:ProfileJson $p
    $allowText = if ($p.profile -eq 'work') { "（使ってよいもの: $(@($p.allow) -join ', ')）" } else { '' }
    Write-Note "$($p.profile)$allowText"
}

function Step-Packages {
    Write-Step "packages: winget のアプリ（windows/packages-$($ProfileName.ToLowerInvariant()).psd1）"
    Install-WingetPackages @(Get-PackageList $ProfileName $With)
    if (Test-Allowed 'wezterm') { Install-WezTerm } else { Write-Note 'WezTerm は飛ばす（職場で wezterm の許可が無い）' }
}

# 端末のフォントは 3 段: HackGen（許可 font）→ CaskaydiaCove + BIZ UDゴシック（許可 nerdfont）→ Cascadia Mono（アイコンなし）
function Step-Fonts {
    if (Test-Allowed 'font') {
        Write-Step 'fonts: HackGen Console NF'
        Install-HackGen
    } elseif (Test-Allowed 'nerdfont') {
        Write-Step "fonts: $script:AltFontFace（font の許可が無いので代わり。日本語は $script:JapaneseFallbackFace）"
        Install-AltNerdFont
    } else {
        Write-Note 'fonts: 飛ばす（職場で font も nerdfont も許可が無い。端末は Cascadia Mono。eza は入れず、シェルと LazyVim はアイコンなし）'
    }
    # Nerd Font が無いことの目印（入らなかったときも）。profile.ps1・.zshrc・LazyVim はこれがあるとアイコンを使わない
    $marker = Join-Path $HOME '.config\dotfiles\no-nerd-font'
    if ((Test-HackGenInstalled) -or (Test-AltNerdFontInstalled)) {
        Remove-Item -LiteralPath $marker -Force -ErrorAction SilentlyContinue
    } elseif (-not (Test-Path -LiteralPath $marker)) {
        New-Item -ItemType Directory -Force (Split-Path $marker) | Out-Null
        Set-Content -LiteralPath $marker -Value 'Nerd Font が無い（windows/lib/setup-core.ps1 の Step-Fonts）' -Encoding utf8
    }
}

function Step-Links {
    Write-Step 'links: 設定のフォルダを dotfiles に向ける'
    Set-Link (Join-Path $HOME '.config\wezterm') (Join-Path $script:Dotfiles '.config\wezterm')
    if (Test-NvimAllowed) {
        Set-Link (Join-Path $env:LOCALAPPDATA 'nvim') (Join-Path $script:Dotfiles '.config\nvim')
    } else {
        Write-Note 'nvim の設定: 飛ばす（職場で nvim の許可が無い）'
    }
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
    $stub = "# dotfiles（windows/setup-*.ps1 が書いた。中身は ~/.dotfiles/windows/profile.ps1）`n" +
        "if (Test-Path (Join-Path `$HOME '.dotfiles\windows\profile.ps1')) { $line }`n"
    if (Test-Path -LiteralPath $target) {
        $current = Get-Content -LiteralPath $target -Raw
        if ($current -eq $stub) { Write-Note "$target（済み）"; return }
        # 前に setup が書いたもの（古い版）は退避せずに書き直す
        if ($current -notmatch '^﻿?# dotfiles（windows/setup') {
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

function Step-Ssh {
    Write-Step 'ssh: WinSCP が Windows の ssh-agent の鍵を使えるように（WinSSH-Pageant）'
    Set-WinSshPageant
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
    Set-Marker 'vanilla-nvim' (-not (Test-Allowed 'lazyvim')) 'LazyVim を使わない（windows/lib/setup-core.ps1 の Step-Nvim）'
    Set-Marker 'no-smart-splits' (-not (Test-Allowed 'smart-splits')) 'smart-splits.nvim の許可が無い'
    if (-not (Test-NvimAllowed)) {
        if (Test-Command nvim) { Write-Warn 'Neovim が入っているが、職場で nvim の許可が無い（消さないので、申請するか手で外す）' }
        return
    }
    if (-not (Test-Command nvim)) { Write-Note 'nvim: 飛ばす（Neovim が無い）'; return }
    if (-not (Test-LazyVimAllowed)) {
        Write-Step 'nvim: プラグインなしの設定（LazyVim に近いキー）'
        if (Test-Allowed 'smart-splits') { Install-SmartSplitsPack }
        return
    }
    Write-Step 'nvim: LazyVim のプラグインを lazy-lock.json の版で入れる'
    nvim --headless '+Lazy! restore' +qa
    if ($LASTEXITCODE -ne 0) { Write-Warn 'プラグインの導入が終わらなかった: nvim を一度開けば続きが入る' }
}

# LazyVim を使わないときの smart-splits: Neovim の標準のパッケージの場所に、決めた commit を置く
function Install-SmartSplitsPack {
    $commit = 'ac11b8ed1efe7cca7bb3eae9c588163c926c6894'   # .config/nvim/lua/plugins/smart-splits.lua と同じ
    $dir = Join-Path $env:LOCALAPPDATA 'nvim-data\site\pack\dotfiles\start\smart-splits.nvim'
    if (-not (Test-Path -LiteralPath $dir)) {
        git clone --quiet --no-checkout https://github.com/mrjones2014/smart-splits.nvim.git $dir
        if ($LASTEXITCODE -ne 0) { Write-Warn 'smart-splits.nvim を取れなかった'; return }
    }
    git -C $dir -c advice.detachedHead=false checkout --quiet $commit
    if ($LASTEXITCODE -ne 0) { Write-Warn "smart-splits.nvim を $commit にできなかった" } else { Write-Note 'smart-splits.nvim（固定の版）' }
}

function Step-Vscode {
    if (-not (Test-Allowed 'vscode')) { Write-Note 'vscode: 飛ばす（許可が無い）'; return }
    if (-not (Get-CodeCli)) { Write-Note 'vscode: 飛ばす（VS Code が入っていない）'; return }
    Write-Step 'vscode: 設定と拡張（版は pins/vscode-extensions.json）'
    Set-VsCodeSettings
    Set-VsCodeKeybindings
    Install-VsCodeExtensions
}

function Step-Zed {
    if (-not (Test-ZedWanted)) {
        if ((Get-ZedExe) -and (Test-NvimAllowed)) { Write-Warn 'Zed が入っているが、Neovim が使えるので要らない（消さないので、要らなければ手で外す）' }
        return
    }
    Write-Step 'zed: AI・自動更新・送信を切る（.config/zed/settings.json）'
    Set-ZedSettings
}

# キーの一覧の透かし（Ctrl+Alt+/）。サインインで起動するように登録して、今も起動し直す。
# 職場は未確認（docs/cheatsheet-plan.md の K5）なので入れない
function Step-Cheatsheet {
    if ($ProfileName -ne 'Home') { Write-Note 'cheatsheet: 飛ばす（職場で使えるかは未確認）'; return }
    Write-Step 'cheatsheet: キーの一覧の透かし（Ctrl+Alt+/。windows/overlay/cheatsheet.ps1）'
    $script = Join-Path $script:Dotfiles 'windows\overlay\cheatsheet.ps1'
    # conhost --headless: サインインのときにコンソールの窓（Windows Terminal）を出さない
    $conhost = Join-Path $env:SystemRoot 'System32\conhost.exe'
    $arguments = "--headless powershell.exe -NoProfile -Sta -ExecutionPolicy Bypass -File `"$script`""
    Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'cheatsheet (dotfiles)' -Value "`"$conhost`" $arguments"
    # 前のものは止めて、今の中身で起動し直す
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
        Where-Object { $_.CommandLine -like '*\windows\overlay\cheatsheet.ps1*' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Process -FilePath $conhost -ArgumentList $arguments
}

function Step-Wsl {
    Write-Step 'wsl: Linux 側'
    $distros = @(Get-WslDistros)
    if (-not $distros.Count) {
        $d = if ($ProfileName -eq 'Work') { 'Ubuntu-24.04' } else { 'FedoraLinux-<版>' }
        Write-Note "WSL のディストリビューションが無い。入れるには: wsl --install -d $d（名前は wsl --list --online。再起動が要ることがある）"
    } else {
        Write-Note "WSL: $($distros -join ', ')"
    }
    Write-Note "Linux 側の設定は、WSL の中で: git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles && ~/.dotfiles/linux/install-$($ProfileName.ToLowerInvariant()).sh"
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
