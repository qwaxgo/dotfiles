<#
.SYNOPSIS
  職場の Windows の更新（入口）。公開から 7 日経ったものだけ。自宅は update-home.ps1

.DESCRIPTION
    pwsh -File $HOME\.dotfiles\windows\update-work.ps1           # ふだん
    pwsh -File $HOME\.dotfiles\windows\update-work.ps1 -DryRun   # 何が更新されるかだけ

  ロック（-Bump）は自宅で新しくして push する。職場はそれを pull して合わせるだけ。
  winget のアプリの更新は、allow に winget-client があるときだけ。ステップ: docs/windows.md
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [string[]]$Only,
    [string[]]$Skip
)
& (Join-Path $PSScriptRoot 'lib\update-core.ps1') -ProfileName Work @PSBoundParameters
exit $LASTEXITCODE
