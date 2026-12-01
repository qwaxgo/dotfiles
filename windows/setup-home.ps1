<#
.SYNOPSIS
  自宅の Windows のセットアップ（入口）。職場は setup-work.ps1（別のファイル。取り違えの事故を防ぐ）

.DESCRIPTION
  windows/packages-home.psd1 のアプリと、端末・エディタ・キー配置の設定。この PC が職場として設定してあれば止まる。

    git clone https://github.com/qwaxgo/dotfiles.git $HOME\.dotfiles
    powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup-home.ps1
    pwsh -File $HOME\.dotfiles\windows\setup-home.ps1 -With creative,games   # 任意のアプリも
    pwsh -File $HOME\.dotfiles\windows\setup-home.ps1 -Only terminal,pwsh    # 一部だけ

  ステップと詳しいこと: docs/windows.md。更新は windows/update-home.ps1。
#>
[CmdletBinding()]
param(
    [string[]]$With,
    [string[]]$Only,
    [string[]]$Skip
)
& (Join-Path $PSScriptRoot 'lib\setup-core.ps1') -ProfileName Home @PSBoundParameters
exit $LASTEXITCODE
