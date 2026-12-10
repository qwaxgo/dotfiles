# Windows Terminal の設定（windows/terminal/dotfiles.json を settings.json に足す）と、
# WezTerm の起動先をスタートメニューに（PowerToys Run・コマンド パレット・Windows の検索から開ける）
. (Join-Path $PSScriptRoot 'common.ps1')

function Get-WTSettingsPath {
    foreach ($p in @(
            (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json')
            (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json')
            (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json')
        )) {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    # まだ一度も開いていない: ストア版の場所に作る（足りない所は Windows Terminal が埋める）
    Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
}

function Get-List($Dict, [string]$Key) {
    if ($Dict.Contains($Key) -and $null -ne $Dict[$Key]) { return @($Dict[$Key]) }
    @()
}

function Set-WindowsTerminalSettings([string]$Path) {
    $path = if ($Path) { $Path } else { Get-WTSettingsPath }
    $frag = Read-JsonFile (Join-Path $script:Dotfiles 'windows\terminal\dotfiles.json')
    $s = Read-JsonFile $path
    if ($s) {
        New-Item -ItemType Directory -Force -Path $script:BackupDir | Out-Null
        Copy-Item -LiteralPath $path -Destination (Join-Path $script:BackupDir 'windows-terminal-settings.json')
    } else {
        $s = [ordered]@{ '$schema' = 'https://aka.ms/terminal-profiles-schema' }
    }
    if (-not $s.Contains('profiles') -or $s.profiles -is [array]) {
        $s.profiles = [ordered]@{ defaults = [ordered]@{}; list = @(Get-List $s 'profiles') }
    }
    if (-not $s.profiles.Contains('defaults')) { $s.profiles.defaults = [ordered]@{} }
    if (-not $s.profiles.Contains('list')) { $s.profiles.list = @() }

    $s.defaultProfile = $frag.defaultProfile
    # 閉じたときのタブ・ペインを次に開いたとき戻す（WezTerm の harbor が使えない職場でも、近いことができる）
    foreach ($k in $frag.global.Keys) { $s[$k] = $frag.global[$k] }
    foreach ($k in $frag.defaults.Keys) { $s.profiles.defaults[$k] = $frag.defaults[$k] }
    # HackGen が無い（職場で font の許可が無い）ときの代わり（見つからないという警告を出さない）:
    # CaskaydiaCove Nerd Font（許可 nerdfont）か Windows 標準の Cascadia Mono。どちらも日本語の字が無いので、
    # Windows 標準の BIZ UDゴシックを後ろに並べる（1.21 から、CSS の font-family のように並べて書ける）
    if ((Get-Command Test-HackGenInstalled -ErrorAction SilentlyContinue) -and -not (Test-HackGenInstalled)) {
        $first = if (Test-AltNerdFontInstalled) { $script:AltFontFace } else { 'Cascadia Mono' }
        $s.profiles.defaults['font'] = [ordered]@{ face = "$first, $script:JapaneseFallbackFace"; size = $frag.defaults.font.size }
    }

    foreach ($p in $s.profiles.list) {
        if ($frag.hide -contains $p.name) { $p.hidden = $true }
        # WSL: Linux のホームで開く（既定は Windows のホーム）
        if ($p.Contains('source') -and $p.source -eq 'Microsoft.WSL' -and -not $p.Contains('startingDirectory') -and -not $p.Contains('commandline')) {
            $p.commandline = "wsl.exe -d $($p.name) --cd ~"
        }
    }

    $s.schemes = @(Get-List $s 'schemes' | Where-Object { $frag.schemes.name -notcontains $_.name }) + @($frag.schemes)

    # 1.21 からの形: actions（id と command）と keybindings（id と keys）。同じキー・同じ id の古いものは外す
    $ids = @($frag.actions | ForEach-Object { $_.id })
    $keys = @($frag.actions | ForEach-Object { $_.keys })
    $ours = {
        param($e)
        $e -is [System.Collections.IDictionary] -and (($e.Contains('id') -and $ids -contains $e.id) -or ($e.Contains('keys') -and $keys -contains $e.keys))
    }
    $actions = @(Get-List $s 'actions' | Where-Object { -not (& $ours $_) })
    $bindings = @(Get-List $s 'keybindings' | Where-Object { -not (& $ours $_) })
    $s.actions = $actions + @($frag.actions | ForEach-Object { [ordered]@{ command = $_.command; id = $_.id } })
    $s.keybindings = $bindings + @($frag.actions | ForEach-Object { [ordered]@{ id = $_.id; keys = $_.keys } })

    Write-JsonFile $path $s
    Write-Note "Windows Terminal: $path（前の設定は $script:BackupDir）"
}

# ---------------------------------------------------------------- スタートメニュー
function Get-WslDistros {
    Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss' -ErrorAction SilentlyContinue |
        ForEach-Object { (Get-ItemProperty $_.PSPath).DistributionName } |
        Where-Object { $_ -and $_ -notmatch '^(rancher-desktop|docker-desktop)' }
}

function Get-WezTermGui {
    foreach ($p in @(
            (Join-Path $env:ProgramFiles 'WezTerm\wezterm-gui.exe')
            (Join-Path $env:LOCALAPPDATA 'Programs\WezTerm\wezterm-gui.exe')
        )) {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    (Get-Command wezterm-gui.exe -ErrorAction SilentlyContinue).Source
}

function Set-WezTermShortcuts {
    $gui = Get-WezTermGui
    if (-not $gui) { Write-Warn 'WezTerm が無いのでスタートメニューの項目は作らない'; return }
    $dir = Join-Path ([Environment]::GetFolderPath('Programs')) 'WezTerm (dotfiles)'
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Get-ChildItem -LiteralPath $dir -Filter '*.lnk' | Remove-Item -Force
    $shell = New-Object -ComObject WScript.Shell
    $items = @([pscustomobject]@{ Name = 'WezTerm - PowerShell'; Args = 'start' })
    foreach ($d in Get-WslDistros) {
        $items += [pscustomobject]@{ Name = "WezTerm - $d"; Args = "start --domain WSL:$d" }
    }
    foreach ($i in $items) {
        $lnk = $shell.CreateShortcut((Join-Path $dir "$($i.Name).lnk"))
        $lnk.TargetPath = $gui
        $lnk.Arguments = $i.Args
        $lnk.WorkingDirectory = $HOME
        $lnk.IconLocation = "$gui,0"
        $lnk.Save()
        Write-Note "スタートメニュー: $($i.Name)"
    }
}
