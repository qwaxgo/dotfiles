# サンドボックスでセットアップの後に、入ったものを確かめる（bootstrap.ps1 から PowerShell 7 で）
. (Join-Path $PSScriptRoot '..\lib\winget.ps1')

$name = if ((Get-DotfilesProfile).profile -eq 'work') { 'Work' } else { 'Home' }
"== winget（$name）"
foreach ($id in @(Get-PackageList $name @())) {
    $ok = Test-WingetInstalled $id
    '{0} {1}' -f $(if ($ok) { 'OK  ' } else { 'NG  ' }), $id
}

"`n== プロファイル（新しい pwsh で読まれるか）"
$p = $PROFILE.CurrentUserCurrentHost
"$p exists=$(Test-Path $p)"
pwsh -Command '"STARSHIP_CONFIG=$env:STARSHIP_CONFIG EDITOR=$env:EDITOR"' 2>&1

"`n== Windows Terminal"
$wt = Get-ChildItem "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal*\LocalState\settings.json" -ErrorAction SilentlyContinue | Select-Object -First 1
if ($wt) { $j = Get-Content $wt.FullName -Raw | ConvertFrom-Json; "defaultProfile=$($j.defaultProfile)" } else { 'settings.json が無い' }

"`n== profile.json"
Get-Content "$HOME\.config\dotfiles\profile.json" -Raw -ErrorAction SilentlyContinue

"`n== WezTerm"
$gui = Join-Path $env:LOCALAPPDATA 'Programs\WezTerm\wezterm.exe'
if (Test-Path $gui) { & $gui --version } else { 'WezTerm が無い' }

"`n== フォント・リンク・kanata・nvim"
"HackGen: " + [bool](Get-ChildItem "$env:LOCALAPPDATA\Microsoft\Windows\Fonts\HackGen*" -ErrorAction SilentlyContinue)
"wezterm link: " + (Test-Path "$HOME\.config\wezterm\wezterm.lua")
"nvim link: " + (Test-Path "$env:LOCALAPPDATA\nvim\init.lua")
"kanata running: " + [bool](Get-Process kanata* -ErrorAction SilentlyContinue)
"lazy plugins: " + @(Get-ChildItem "$env:LOCALAPPDATA\nvim-data\lazy" -Directory -ErrorAction SilentlyContinue).Count
