# SSH の鍵: Windows の ssh-agent（OpenSSH）に置いた鍵を、WinSCP（と PuTTY 系）からも使えるようにする
#
# WinSCP は Pageant（PuTTY の鍵のエージェント）としか話せない。WinSSH-Pageant（NathanBeals.WinSSH-Pageant、
# github.com/ndbeals/winssh-pageant、BSD-3-Clause）が Pageant のふりをして、Windows の ssh-agent に取り次ぐ。
# WinSCP は既定で「Pageant で認証する」が有効なので、WinSCP 側の設定は要らない。
# 鍵は Windows の ssh-agent に 1 か所（WSL も wsl2-ssh-agent で同じものを使う。linux/install-*.sh の wsl）。
. (Join-Path $PSScriptRoot 'common.ps1')

function Get-WinSshPageantExe {
    foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, (Join-Path $env:LOCALAPPDATA 'Programs'))) {
        if (-not $root -or -not (Test-Path -LiteralPath $root)) { continue }
        $hit = Get-ChildItem -LiteralPath $root -Directory -Filter '*pageant*' -ErrorAction SilentlyContinue |
            ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Recurse -Filter 'winssh-pageant*.exe' -ErrorAction SilentlyContinue } |
            Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    $null
}

# インストーラーがサインイン時の起動を登録したか（Run キーかスタートアップのフォルダ）
function Test-WinSshPageantAutostart {
    foreach ($key in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run') {
        $props = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue
        if ($props -and ($props.PSObject.Properties | Where-Object { "$($_.Value)" -match 'winssh-pageant' })) { return $true }
    }
    foreach ($dir in @([Environment]::GetFolderPath('Startup'), [Environment]::GetFolderPath('CommonStartup'))) {
        if ($dir -and (Get-ChildItem -LiteralPath $dir -Filter '*pageant*' -ErrorAction SilentlyContinue)) { return $true }
    }
    $false
}

function Set-WinSshPageant {
    $svc = Get-Service ssh-agent -ErrorAction SilentlyContinue
    if (-not $svc) {
        Write-Warn 'Windows に OpenSSH クライアントが無い: 設定 > システム > オプション機能 > OpenSSH クライアント'
    } elseif ($svc.Status -ne 'Running') {
        Write-Warn ('Windows の ssh-agent サービスが止まっている。管理者の PowerShell で: ' +
            'Set-Service ssh-agent -StartupType Automatic; Start-Service ssh-agent（鍵は ssh-add で入れる）')
    } else {
        Write-Note 'ssh-agent（Windows）: 動いている'
    }

    $exe = Get-WinSshPageantExe
    if (-not $exe) { Write-Warn 'WinSSH-Pageant が見つからない（packages で NathanBeals.WinSSH-Pageant が入らなかった？）'; return }
    if (Test-WinSshPageantAutostart) {
        Write-Note 'WinSSH-Pageant: サインイン時に起動する（インストーラーの登録）'
    } else {
        Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'winssh-pageant (dotfiles)' -Value "`"$exe`""
        Write-Note 'WinSSH-Pageant: サインイン時に起動するように登録した'
    }
    if (-not (Get-Process -Name 'winssh-pageant*' -ErrorAction SilentlyContinue)) {
        Start-Process -FilePath $exe -WindowStyle Hidden
    }
    Write-Note 'WinSCP は Pageant 経由で Windows の ssh-agent の鍵を使う（WinSCP の設定は要らない）'
}
