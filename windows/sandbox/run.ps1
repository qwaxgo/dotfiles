<#
.SYNOPSIS
  windows/setup-home.ps1 / setup-work.ps1 を Windows サンドボックス（まっさらな Windows）で通しで試す

.DESCRIPTION
    pwsh -File $HOME\.dotfiles\windows\sandbox\run.ps1            # 自宅の設定で
    pwsh -File $HOME\.dotfiles\windows\sandbox\run.ps1 -Work      # 職場の設定で（許可はサンドボックスの窓で聞かれる）
    pwsh -File $HOME\.dotfiles\windows\sandbox\run.ps1 -Work -Allow nvim,wezterm   # 許可を渡して聞かない
    pwsh -File $HOME\.dotfiles\windows\sandbox\run.ps1 -Only packages,wezterm   # 一部のステップだけ

  このリポジトリ（手元の未コミットの変更も含む）を読み取り専用でサンドボックスに見せ、中で ~\.dotfiles にコピーして、
  winget を入れてから Windows PowerShell 5.1 で setup-home.ps1（-Work なら setup-work.ps1）を実行する。結果は %LOCALAPPDATA%\dotfiles\sandbox\<日時>\ に
  （setup.log: セットアップの出力、check.txt: 入ったもの、winget-*.log）。サンドボックスは閉じると全部消える。
  Windows の機能「Windows サンドボックス」が要る（Pro 以上）。
#>
[CmdletBinding()]
param([switch]$Work, [string[]]$Allow, [string[]]$Only)

$ErrorActionPreference = 'Stop'
$exe = Join-Path $env:windir 'System32\WindowsSandbox.exe'
if (-not (Test-Path $exe)) { throw 'Windows サンドボックスが無い: 「Windows の機能の有効化または無効化」で有効にする' }

$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$out = Join-Path $env:LOCALAPPDATA ("dotfiles\sandbox\" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Force -Path $out | Out-Null
# 職場で -Allow が無ければ、サンドボックスの窓でウィザードが許可を聞く
if ($Allow -and -not $Work) { throw '-Allow は -Work のときだけ' }
$entry = if ($Work) { 'setup-work.ps1' } else { 'setup-home.ps1' }
Set-Content -LiteralPath (Join-Path $out 'entry.txt') -Value $entry
$setupArgs = @()
if ($Allow) { $setupArgs += '-Allow'; $setupArgs += ($Allow -join ',') }
if ($Only) { $setupArgs += '-Only'; $setupArgs += ($Only -join ',') }
$setupArgs = $setupArgs -join ' '
Set-Content -LiteralPath (Join-Path $out 'args.txt') -Value $setupArgs

$wsb = @"
<Configuration>
  <Networking>Enable</Networking>
  <MemoryInMB>8192</MemoryInMB>
  <MappedFolders>
    <MappedFolder><HostFolder>$repo</HostFolder><SandboxFolder>C:\dotfiles-src</SandboxFolder><ReadOnly>true</ReadOnly></MappedFolder>
    <MappedFolder><HostFolder>$out</HostFolder><SandboxFolder>C:\sandbox-out</SandboxFolder><ReadOnly>false</ReadOnly></MappedFolder>
  </MappedFolders>
  <LogonCommand>
    <Command>powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell.exe -ArgumentList '-NoExit','-NoProfile','-ExecutionPolicy','Bypass','-File','C:\dotfiles-src\windows\sandbox\bootstrap.ps1'"</Command>
  </LogonCommand>
</Configuration>
"@
$wsbPath = Join-Path $out 'dotfiles.wsb'
Set-Content -LiteralPath $wsbPath -Value $wsb -Encoding UTF8
Start-Process -FilePath $exe -ArgumentList "`"$wsbPath`""
Write-Host "==> サンドボックスを起動した。結果: $out（終わると done.txt ができる）" -ForegroundColor Blue
$out
