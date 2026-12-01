# PowerToys が無い Windows（職場など）で、スリープさせないための小さな常駐。glue/awake.lua が起動・停止する。
# SetThreadExecutionState で「システムは必要」と伝え続け、ParentPid（WezTerm）が終わるか、PID ファイルが
# 消されたら終わる（終われば Windows の既定の動きに戻る）。
param(
    [Parameter(Mandatory)] [int] $ParentPid,
    [Parameter(Mandatory)] [string] $PidFile,
    [switch] $Display
)
$ErrorActionPreference = 'Stop'
Add-Type -Namespace Dotfiles -Name Power -MemberDefinition @'
[DllImport("kernel32.dll")]
public static extern uint SetThreadExecutionState(uint esFlags);
'@
$ES_CONTINUOUS = [uint32]'0x80000000'
$ES_SYSTEM_REQUIRED = [uint32]'0x00000001'
$ES_DISPLAY_REQUIRED = [uint32]'0x00000002'
$flags = $ES_CONTINUOUS -bor $ES_SYSTEM_REQUIRED
if ($Display) { $flags = $flags -bor $ES_DISPLAY_REQUIRED }

Set-Content -Path $PidFile -Value $PID -NoNewline
try {
    [void][Dotfiles.Power]::SetThreadExecutionState($flags)
    while ((Test-Path $PidFile) -and (Get-Process -Id $ParentPid -ErrorAction SilentlyContinue)) {
        Start-Sleep -Seconds 5
    }
} finally {
    [void][Dotfiles.Power]::SetThreadExecutionState($ES_CONTINUOUS)
    if ((Get-Content $PidFile -Raw -ErrorAction SilentlyContinue) -eq "$PID") { Remove-Item $PidFile -ErrorAction SilentlyContinue }
}
