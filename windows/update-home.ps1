<#
.SYNOPSIS
  自宅の Windows の更新（入口）。公開から 7 日経ったものだけ。職場は update-work.ps1

.DESCRIPTION
    pwsh -File $HOME\.dotfiles\windows\update-home.ps1           # ふだん
    pwsh -File $HOME\.dotfiles\windows\update-home.ps1 -DryRun   # 何が更新されるかだけ
    pwsh -File $HOME\.dotfiles\windows\update-home.ps1 -Bump     # ロックも新しくする（結果はコミットして push）

  ステップ: docs/windows.md。考え方: docs/cooldown.md
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [switch]$Bump,
    [string[]]$Only,
    [string[]]$Skip
)
& (Join-Path $PSScriptRoot 'lib\update-core.ps1') -ProfileName Home @PSBoundParameters
exit $LASTEXITCODE
