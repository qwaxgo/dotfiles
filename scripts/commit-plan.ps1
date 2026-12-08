<#
.SYNOPSIS
    Claude が書いたコミットの予定（.git/commit-plan.json）を、ワンボタンで全部コミットする。
.DESCRIPTION
    Claude は作業の最後に、作業ごとのコミット（メッセージとパス）を .git/commit-plan.json に書く（.git の中なので
    リポジトリには入らない）。このスクリプトはそれを上から順にコミットし、終わったら予定を消す。
    古い予定を二度実行する事故を防ぐため、次のときは何もせずに止まる:
      - 予定を作ったときの HEAD と今の HEAD が違う（もうコミットした・ほかでコミットした）
      - 先に git add 済みのものがある（予定に無いものが混ざる）
      - 予定のパスに変更が無いコミットがある
    使い方（リポジトリの直下で）:
      pwsh -File scripts\commit-plan.ps1          # 全部コミット
      pwsh -File scripts\commit-plan.ps1 -Push    # 全部コミットして push
      pwsh -File scripts\commit-plan.ps1 -DryRun  # 何をするかだけ
    予定の形:
      { "head": "<予定を作ったときの HEAD>", "trailer": "Co-Authored-By: ...",
        "commits": [ { "message": "feat:...", "paths": ["linux/lib.sh", "docs/usage.md"] } ] }
#>
[CmdletBinding()]
param(
    [switch]$Push,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 3

$repo = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $repo
$planPath = Join-Path $repo '.git\commit-plan.json'

function Stop-Plan([string]$msg) {
    Write-Host "!! $msg" -ForegroundColor Red
    Write-Host '   何もコミットしていない（予定はそのまま）。Claude に予定を作り直してもらう' -ForegroundColor DarkGray
    exit 1
}
function Invoke-Git {
    & git @args
    if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') が失敗（$LASTEXITCODE）" }
}

if (-not (Test-Path -LiteralPath $planPath)) {
    Write-Host '==> コミットの予定が無い（.git/commit-plan.json）。もう済んでいるか、Claude がまだ書いていない'
    exit 0
}
$plan = Get-Content -LiteralPath $planPath -Raw -Encoding utf8 | ConvertFrom-Json
$head = (& git rev-parse HEAD).Trim()
if ($plan.head -and $plan.head -ne $head) {
    Stop-Plan "予定を作ったときの HEAD（$($plan.head.Substring(0, 7))）と今の HEAD（$($head.Substring(0, 7))）が違う"
}
& git diff --cached --quiet
if ($LASTEXITCODE -ne 0) { Stop-Plan '先に git add されたものがある（git restore --staged . で戻してから）' }

# 先に全部確かめる（途中で止まって半分だけコミット、を避ける）
$i = 0
foreach ($c in $plan.commits) {
    $i++
    if (-not $c.message -or -not $c.paths) { Stop-Plan "$i 番目の予定にメッセージかパスが無い" }
    $changed = & git status --porcelain -- @($c.paths)
    if (-not $changed) { Stop-Plan "$i 番目（$($c.message)）のパスに変更が無い: $($c.paths -join ' ')" }
}

$tmp = [IO.Path]::GetTempFileName()
$utf8 = New-Object Text.UTF8Encoding($false)
try {
    foreach ($c in $plan.commits) {
        Write-Host "==> $($c.message)" -ForegroundColor Cyan
        foreach ($p in $c.paths) { Write-Host "    $p" -ForegroundColor DarkGray }
        if ($DryRun) { continue }
        Invoke-Git add -A -- @($c.paths)
        $text = $c.message
        if ($plan.PSObject.Properties['trailer'] -and $plan.trailer) { $text += "`n`n" + $plan.trailer }
        [IO.File]::WriteAllText($tmp, $text + "`n", $utf8)
        Invoke-Git commit -q -F $tmp
    }
} finally {
    Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue
}
if ($DryRun) { Write-Host '==> -DryRun なので何もしていない'; exit 0 }

Remove-Item -LiteralPath $planPath
Write-Host '==> コミットした（予定は消した）' -ForegroundColor Green
& git log --oneline -n $plan.commits.Count
$left = & git status --porcelain
if ($left) {
    Write-Host '-> 予定に無い変更が残っている（Claude の作業でなければそのままでよい）:' -ForegroundColor Yellow
    $left | ForEach-Object { Write-Host "   $_" }
}
if ($Push) {
    Write-Host '==> git push' -ForegroundColor Cyan
    Invoke-Git push
}
