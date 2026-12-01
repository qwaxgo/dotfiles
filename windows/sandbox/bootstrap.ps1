# Windows サンドボックスの中で動く（run.ps1 が起動する。Windows PowerShell 5.1 で読めること）
# サンドボックスには winget が無いので、winget 公式の PowerShell モジュールで入れてから setup-home.ps1 / setup-work.ps1 を実行する。
# ここで入れる winget とモジュールは 7 日待ちの対象外（試すためだけで、サンドボックスごと消える）
$ErrorActionPreference = 'Stop'
$out = 'C:\sandbox-out'
function Write-Done([string]$Text) { Set-Content -LiteralPath (Join-Path $out 'done.txt') -Value $Text }

try {
    Start-Transcript -LiteralPath (Join-Path $out 'bootstrap.log') | Out-Null
    $dest = Join-Path $HOME '.dotfiles'
    Write-Host "==> dotfiles を $dest にコピー" -ForegroundColor Blue
    robocopy 'C:\dotfiles-src' $dest /E /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy が失敗した（$LASTEXITCODE）" }

    Write-Host '==> winget を入れる（Microsoft.WinGet.Client の Repair-WinGetPackageManager）' -ForegroundColor Blue
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope CurrentUser | Out-Null
    Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
    Install-Module -Name Microsoft.WinGet.Client -Scope CurrentUser -Force -AllowClobber
    Import-Module Microsoft.WinGet.Client
    Repair-WinGetPackageManager -AllUsers -Latest
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User') +
        ';' + (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps')
    winget --version
    Stop-Transcript | Out-Null

    # ふつうの手順と同じに（README）。出力はセットアップ自身が DOTFILES_LOG に書く（パイプしない）
    $env:DOTFILES_LOG = Join-Path $out 'setup.log'
    $setupArgs = @((Get-Content -LiteralPath (Join-Path $out 'args.txt') -ErrorAction SilentlyContinue) -split ' ' | Where-Object { $_ })
    $start = Get-Date
    $entry = (Get-Content -LiteralPath (Join-Path $out 'entry.txt') -ErrorAction SilentlyContinue | Select-Object -First 1)
    if (-not $entry) { $entry = 'setup-home.ps1' }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dest "windows\$entry") @setupArgs
    $code = $LASTEXITCODE
    $minutes = [math]::Round(((Get-Date) - $start).TotalMinutes, 1)

    # 確かめる（PowerShell 7 で。プロファイルが読まれるかも）
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User') +
        ';' + (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps')
    & pwsh.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dest 'windows\sandbox\check.ps1') *> (Join-Path $out 'check.txt')
    Copy-Item -Path (Join-Path $env:TEMP 'dotfiles-winget-*.log') -Destination $out -ErrorAction SilentlyContinue
    Write-Done "$entry 終了コード $code、$minutes 分"
    Write-Host "==> 終わり（終了コード $code、$minutes 分）。結果はホストの run.ps1 が出したフォルダに" -ForegroundColor Green
} catch {
    try { Stop-Transcript | Out-Null } catch { }
    Write-Done "bootstrap で失敗: $($_.Exception.Message)"
    Write-Host "bootstrap で失敗: $($_.Exception.Message)" -ForegroundColor Red
}
