# HackGen Console NF（端末のフォント。Nerd Fonts のアイコン入り）。winget に無いので GitHub のリリースから。
# 版と sha256 は pins/releases.json の hackgen（7 日経った正式リリース）。自分のユーザーに入れる（管理者は要らない）
. (Join-Path $PSScriptRoot 'common.ps1')

$script:FontFamily = 'HackGen Console NF'

function Test-HackGenInstalled {
    foreach ($key in 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts', 'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\Fonts') {
        $props = Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue
        if ($props -and ($props.PSObject.Properties.Name -match '^HackGen ?Console ?NF')) { return $true }
    }
    foreach ($dir in (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'), (Join-Path $env:WINDIR 'Fonts')) {
        if (Get-ChildItem -LiteralPath $dir -Filter 'HackGenConsoleNF-*.ttf' -ErrorAction SilentlyContinue) { return $true }
    }
    $false
}

function Install-HackGen([switch]$Force) {
    $pin = Get-ReleasePin 'hackgen'
    if (-not $Force -and (Test-HackGenInstalled)) {
        Write-Note "$script:FontFamily（入っている）"
        if (-not (Get-InstalledPin 'hackgen')) { Set-InstalledPin 'hackgen' $pin.tag }
        return
    }
    Write-Step "$script:FontFamily $($pin.tag) を入れる"
    $dl = Join-Path ([IO.Path]::GetTempPath()) ("dotfiles-dl-" + [guid]::NewGuid().ToString('N'))
    $zip = Get-PinnedAsset 'hackgen' 'nf' $dl
    $dir = Expand-ToNewDir $zip
    try {
        $fontsDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
        New-Item -ItemType Directory -Force -Path $fontsDir | Out-Null
        $reg = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
        New-Item -Path $reg -Force -ErrorAction SilentlyContinue | Out-Null
        foreach ($ttf in Get-ChildItem -LiteralPath $dir -Recurse -Filter 'HackGenConsoleNF-*.ttf') {
            $dest = Join-Path $fontsDir $ttf.Name
            try {
                Copy-Item -LiteralPath $ttf.FullName -Destination $dest -Force -ErrorAction Stop
            } catch {
                Write-Warn "$($ttf.Name) を上書きできない（使用中）。サインインし直してから -Force で"
                continue
            }
            $style = $ttf.BaseName -replace '^HackGenConsoleNF-', ''
            Set-ItemProperty -Path $reg -Name "$script:FontFamily $style (TrueType)" -Value $dest
            Write-Note $ttf.Name
        }
        Set-InstalledPin 'hackgen' $pin.tag
    } finally {
        Remove-Item -LiteralPath $dir, $dl -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Note '開いているアプリは、開き直すと新しいフォントが見える'
}
