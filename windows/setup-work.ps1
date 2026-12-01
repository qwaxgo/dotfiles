<#
.SYNOPSIS
  職場の Windows のセットアップ（入口）。自宅は setup-home.ps1（別のファイル。取り違えの事故を防ぐ）

.DESCRIPTION
  開発に最低限要る端末とエディタのセット（windows/packages-work.psd1）と、許可が出たものだけを入れる。
  最初に、許可（allow）の表を 1 つずつ聞く（項目は allow.json。答えはこの PC の ~/.config/dotfiles/profile.json に
  だけ書き、リポジトリには入れない）。この PC が自宅として設定してあれば止まる。

    git clone https://github.com/qwaxgo/dotfiles.git $HOME\.dotfiles
    powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup-work.ps1
    pwsh -File $HOME\.dotfiles\windows\setup-work.ps1 -NoWizard              # 許可の表を聞かない（今のまま）
    pwsh -File $HOME\.dotfiles\windows\setup-work.ps1 -Allow nvim,wezterm    # 許可を足す（聞かない）
    pwsh -File $HOME\.dotfiles\windows\setup-work.ps1 -Only terminal,pwsh    # 一部だけ

  ステップと詳しいこと: docs/windows.md。許可が出なかったときの代わり: docs/work-fallbacks.md。
  更新は windows/update-work.ps1。
#>
[CmdletBinding()]
param(
    [string[]]$Allow,
    [switch]$NoWizard,
    [string[]]$Only,
    [string[]]$Skip
)
& (Join-Path $PSScriptRoot 'lib\setup-core.ps1') -ProfileName Work @PSBoundParameters
exit $LASTEXITCODE
