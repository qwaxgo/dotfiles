# winget: 入れる（setup-*.ps1）と、7 日待ってから更新する（update-*.ps1）
#
# winget には「公開から N 日経った版だけ」という設定が無いので、自分で待つ:
#   - update-*.ps1 を実行するたびに、各アプリの「入っている版より新しい版」を、初めて見た日時と一緒に
#     %LOCALAPPDATA%\dotfiles\winget-seen.json に書く
#   - 初めて見てから 7 日経った版のうち、いちばん新しいものに --version を付けて更新する
#   - なので、update-*.ps1 をしばらく実行していなかったときも、すぐには更新しない（見てから 7 日）
#   - 初めてのセットアップ（setup-*.ps1）は、その時点の最新を入れる
# 版の一覧は Microsoft.WinGet.Client（winget 公式の PowerShell モジュール）で読む（表の文字を読まない）
. (Join-Path $PSScriptRoot 'common.ps1')

$script:WingetSeen = Join-Path $script:StateDir 'winget-seen.json'

# 一覧はプロファイルごとに別のファイル（packages-home.psd1 / packages-work.psd1）。職場は自宅の一覧を読まない
function Get-PackageData([ValidateSet('Home', 'Work')][string]$ProfileName) {
    Import-PowerShellDataFile (Join-Path $script:Dotfiles ("windows\packages-{0}.psd1" -f $ProfileName.ToLowerInvariant()))
}

# この PC の機器を 'gpu:nvidia' 'cpu:amd' 'usb:nzxt' の形で返す（PCI・USB のベンダー ID と CPU のメーカー名で見る）
function Get-HardwareTags {
    $vendors = @{ '10DE' = 'nvidia'; '1002' = 'amd'; '8086' = 'intel' }
    foreach ($gpu in @(Get-CimInstance Win32_VideoController)) {
        if ($gpu.PNPDeviceID -match '^PCI\\VEN_([0-9A-F]{4})' -and $vendors[$Matches[1]]) { "gpu:$($vendors[$Matches[1]])" }
    }
    foreach ($cpu in @(Get-CimInstance Win32_Processor)) {
        if ($cpu.Manufacturer -eq 'AuthenticAMD') { 'cpu:amd' }
        if ($cpu.Manufacturer -eq 'GenuineIntel') { 'cpu:intel' }
    }
    # つないでいる USB 機器（NZXT のベンダー ID は 1E71）
    if (Get-CimInstance Win32_PnPEntity | Where-Object { $_.PNPDeviceID -match '^(USB|HID)\\VID_1E71' }) { 'usb:nzxt' }
}

function Get-PackageList([ValidateSet('Home', 'Work')][string]$ProfileName, [string[]]$With, [switch]$Installed) {
    $data = Get-PackageData $ProfileName
    $groups = @($data.Default) + @($With | Where-Object { $_ })
    $ids = foreach ($g in $groups) {
        if (-not $data.Groups.ContainsKey($g)) { Write-Warn "packages-$($ProfileName.ToLowerInvariant()).psd1 に $g というグループは無い"; continue }
        $data.Groups[$g]
    }
    $allow = if ($data.ContainsKey('Allow')) { $data.Allow } else { @{} }
    $requires = if ($data.ContainsKey('Requires')) { $data.Requires } else { @{} }
    $unless = if ($data.ContainsKey('Unless')) { $data.Unless } else { @{} }
    $hardware = if ($requires.Count) { @(Get-HardwareTags | Select-Object -Unique) } else { @() }
    # 許可は 1 つか、全部が要る配列（Neovim は本体 nvim と LazyVim の lazyvim の両方）。'a|b' はどれか 1 つ（eza は font か nerdfont）
    $ids | Select-Object -Unique | Where-Object {
        $missing = @($allow[$_] | Where-Object { $_ -and -not (@($_ -split '\|') | Where-Object { Test-Allowed $_ }) })
        if ($missing.Count) {
            Write-Note "$_ は飛ばす（職場で $(($missing -replace '\|', ' か ') -join '・') の許可が無い）"
            return $false
        }
        if (-not $Installed -and $unless[$_] -and (Get-DotfilesProfile).profile -eq 'work' -and (Test-Allowed $unless[$_])) {
            Write-Note "$_ は飛ばす（$($unless[$_]) の許可があるので要らない）"
            return $false
        }
        $lacking = @($requires[$_] | Where-Object { $_ -and -not (@($_ -split '\|') | Where-Object { $hardware -contains $_ }) })
        if ($lacking.Count) {
            Write-Note "$_ は飛ばす（この PC に $(($lacking -replace '\|', ' か ') -join '・') が無い）"
            return $false
        }
        $true
    }
}

function Test-WingetInstalled([string]$Id, [string]$Source = 'winget') {
    $null = winget list --exact --id $Id --source $Source --accept-source-agreements --disable-interactivity 2>$null
    $LASTEXITCODE -eq 0
}

# -Source winget-font: winget のフォントの置き場（CaskaydiaCove など）
function Install-WingetPackages([string[]]$Ids, [string]$Source = 'winget') {
    if (-not (Test-Command winget)) {
        throw 'winget が無い: Microsoft Store で「アプリ インストーラー」を入れてから、もう一度'
    }
    foreach ($id in $Ids) {
        if (Test-WingetInstalled $id $Source) {
            Write-Note "$id（入っている）"
            continue
        }
        Write-Step "winget install $id"
        # 別のプロセスで動かして待つ。直接呼ぶと、出力をパイプしているとき（Tee・ツールからの実行）に
        # 呼んだ側の PowerShell ごと終わることがあった（2026-12-01、sharkdp.fd の導入中）
        $log = Join-Path ([IO.Path]::GetTempPath()) "dotfiles-winget-$id.log"
        # ほかのインストールが動いている（MSI の 1618 = winget の 0x8A150102）ときは、少し待ってやり直す
        # （サンドボックスで、直前の WSL の導入の後片付けと PowerToys がぶつかった）
        # 1 つが止まったまま（サンドボックスで Microsoft.365Copilot が 10 分以上）でも先へ進むよう、20 分で打ち切る
        $timedOut = $false
        for ($try = 1; $try -le 4; $try++) {
            $p = Start-Process -FilePath winget -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -ArgumentList @(
                'install', '--exact', '--id', $id, '--source', $Source, '--silent',
                '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
            $null = $p.Handle   # 先にハンドルを取っておかないと、終わった後の ExitCode が空になる
            if (-not $p.WaitForExit(20 * 60 * 1000)) {
                $timedOut = $true
                & taskkill.exe /PID $p.Id /T /F 2>&1 | Out-Null
                break
            }
            if ($p.ExitCode -ne -1978334974 -or $try -eq 4) { break }
            Write-Note "ほかのインストールが動いているので 60 秒待ってやり直す（$try/3）"
            Start-Sleep -Seconds 60
        }
        # 進み具合の表示（CR で上書きする行・棒グラフ・回る記号）は落として、最後の数行だけ出す
        (Get-Content -LiteralPath $log -ErrorAction SilentlyContinue) -split "`r" |
            Where-Object { $_ -match '\S' -and $_ -notmatch '[█▒]|^\s*[-\\|/]\s*$' } |
            Select-Object -Last 3 | ForEach-Object { Write-Host "     $_" }
        if ($timedOut) {
            Write-Warn "$id が 20 分で終わらないので打ち切った（あとで setup-*.ps1 -Only packages でもう一度。$log）"
        } elseif ($p.ExitCode -ne 0) {
            Write-Warn "$id が入らなかった（終了コード $($p.ExitCode)、$log）"
        }
    }
    Update-ProcessPath
}

# ---------------------------------------------------------------- PowerShell のモジュール（PSGallery）
# PSGallery も公開日時（PublishedDate）がわかるので、7 日経った版のうち最新を入れる
function Install-AgedModule([string]$Name) {
    $limit = (Get-Date).ToUniversalTime().AddDays(-$script:CooldownDays)
    $candidates = Find-Module -Name $Name -AllVersions -Repository PSGallery -ErrorAction Stop |
        Where-Object { $_.PublishedDate -and $_.PublishedDate.ToUniversalTime() -le $limit -and "$($_.Version)" -notmatch '-' } |
        Sort-Object { [version]"$($_.Version)" } -Descending
    $pick = $candidates | Select-Object -First 1
    if (-not $pick) { Write-Warn "${Name}: $script:CooldownDays 日経った版が無い"; return }
    $have = Get-Module -ListAvailable -Name $Name | Where-Object { $_.Version -eq [version]$pick.Version }
    if ($have) {
        Write-Note "$Name $($pick.Version)（入っている）"
    } else {
        Write-Step "$Name $($pick.Version) を入れる（公開 $($pick.PublishedDate.ToString('yyyy-MM-dd'))）"
        Install-Module -Name $Name -RequiredVersion $pick.Version -Repository PSGallery -Scope CurrentUser -Force -AllowClobber
    }
    Import-Module $Name -RequiredVersion $pick.Version -Force
}

# ---------------------------------------------------------------- 7 日待ってから更新
function Update-WingetPackagesWithCooldown([string[]]$Ids, [switch]$DryRun, [string]$Source = 'winget') {
    Install-AgedModule 'Microsoft.WinGet.Client'
    $seen = Read-JsonFile $script:WingetSeen
    if (-not $seen) { $seen = @{} }
    $now = (Get-Date).ToUniversalTime()
    $limit = $now.AddDays(-$script:CooldownDays)

    foreach ($id in $Ids) {
        $pkg = Get-WinGetPackage -Id $id -MatchOption Equals -Source $Source -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $pkg -or -not $pkg.InstalledVersion) { continue }   # 入っていない（入れるのは setup-*.ps1）
        if (-not $seen.ContainsKey($id)) { $seen[$id] = @{} }
        $installed = $pkg.InstalledVersion
        # AvailableVersions は新しい順。入っている版より前にあるものが「新しい版」
        $newer = foreach ($v in @($pkg.AvailableVersions)) {
            if ($v -eq $installed) { break }
            $v
        }
        if ($pkg.AvailableVersions -notcontains $installed) {
            # 入っている版がもう一覧に無い（古すぎる・別の源）: 比べられるのは IsUpdateAvailable だけ
            $newer = if ($pkg.IsUpdateAvailable) { @($pkg.AvailableVersions)[0] } else { @() }
        }
        foreach ($v in @($newer)) {
            if (-not $seen[$id].ContainsKey($v)) { $seen[$id][$v] = $now.ToString('o') }
        }
        $ready = @($newer) | Where-Object { (ConvertTo-UtcDate $seen[$id][$_]) -le $limit } | Select-Object -First 1
        $waiting = @($newer) | Where-Object { $_ -ne $ready } | Select-Object -First 1
        if ($ready) {
            Write-Step "$id $installed -> $ready（見てから $script:CooldownDays 日以上）"
            if (-not $DryRun) {
                $r = Update-WinGetPackage -Id $id -Version $ready -MatchOption Equals -Source $Source -Mode Silent
                if ($r.Status -ne 'Ok') { Write-Warn "$id の更新: $($r.Status) $($r.ExtendedErrorCode)" }
            }
        } elseif ($waiting) {
            $since = (ConvertTo-UtcDate $seen[$id][$waiting]).ToLocalTime()
            Write-Note "$id $waiting は待ち（$($since.AddDays($script:CooldownDays).ToString('MM/dd HH:mm')) から）"
        }
        # 入れた版・古い版の記録は消す
        foreach ($k in @($seen[$id].Keys)) { if (@($newer) -notcontains $k) { $seen[$id].Remove($k) } }
    }
    if (-not $DryRun) { Write-JsonFile $script:WingetSeen $seen }
}
