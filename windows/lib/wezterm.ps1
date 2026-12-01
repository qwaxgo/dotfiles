# WezTerm 本体（nightly）を GitHub の公式リリースの zip で入れる・7 日待ってから更新する
#
# winget の wez.wezterm.nightly は使わない: どの版の manifest も同じ URL（releases/download/nightly/...）を指していて、
# nightly が出るたびに中身が差し替わるので、winget-pkgs の更新が遅れるとハッシュが合わずに入らない
# （2026-12-01 にサンドボックスで 0x8A150011 = インストーラーのハッシュ不一致）。
#
# nightly は古いビルドが残らないので、7 日待ちは「初めて見たビルドを手元に取っておき、7 日経ったら入れる」でする:
#   - update-*.ps1 のたびに、その時点の nightly の zip を %LOCALAPPDATA%\dotfiles\wezterm\ に落として取っておく
#     （GitHub が出す sha256 で確かめる）
#   - 取っておいたもののうち、初めて見てから 7 日経った最新のものを入れる。それより古いものは消す
#   - 初めてのセットアップ（setup-*.ps1）は、その時点の nightly を入れる（winget のアプリと同じ）
# 入れる先は %LOCALAPPDATA%\Programs\WezTerm（管理者は要らない）。ユーザーの PATH に足す。
. (Join-Path $PSScriptRoot 'common.ps1')

$script:WezTermDir = Join-Path $env:LOCALAPPDATA 'Programs\WezTerm'
$script:WezTermStash = Join-Path $script:StateDir 'wezterm'
$script:WezTermBuilds = Join-Path $script:WezTermStash 'builds.json'
$script:WezTermAsset = 'WezTerm-windows-nightly.zip'

# 今の nightly の zip（URL・sha256・ビルドの日時）
function Get-WezTermNightlyAsset {
    $r = Invoke-RestMethod -Uri 'https://api.github.com/repos/wezterm/wezterm/releases/tags/nightly' -Headers @{ 'User-Agent' = 'dotfiles-setup' }
    $a = $r.assets | Where-Object name -EQ $script:WezTermAsset | Select-Object -First 1
    if (-not $a) { throw "WezTerm の nightly に $script:WezTermAsset が無い" }
    if ("$($a.digest)" -notmatch '^sha256:([0-9a-f]{64})$') { throw "$script:WezTermAsset の sha256 が GitHub から取れない（確かめられないので入れない）" }
    @{ url = $a.browser_download_url; sha256 = $Matches[1]; updated = ([datetime]$a.updated_at).ToUniversalTime().ToString('o') }
}

# 今の nightly を取っておく（同じものがあれば何もしない）。取っておいたものの記録を返す
function Save-WezTermNightly {
    $asset = Get-WezTermNightlyAsset
    $builds = Read-JsonFile $script:WezTermBuilds
    if (-not $builds) { $builds = @{} }
    if (-not $builds.ContainsKey($asset.sha256)) {
        New-Item -ItemType Directory -Force -Path $script:WezTermStash | Out-Null
        $file = Join-Path $script:WezTermStash ($asset.sha256.Substring(0, 12) + '.zip')
        Write-Note "WezTerm の nightly（$((ConvertTo-UtcDate $asset.updated).ToLocalTime().ToString('yyyy-MM-dd HH:mm')) のビルド）を落として取っておく"
        Invoke-WebRequest -Uri $asset.url -OutFile $file -UseBasicParsing
        $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($hash -ne $asset.sha256) {
            Remove-Item -LiteralPath $file -Force
            throw "$script:WezTermAsset の sha256 が違う（$hash、GitHub は $($asset.sha256)）"
        }
        $builds[$asset.sha256] = @{ file = $file; updated = $asset.updated; seen = (Get-Date).ToUniversalTime().ToString('o') }
        Write-JsonFile $script:WezTermBuilds $builds
    }
    @{ builds = $builds; latest = $asset.sha256 }
}

# 取っておいた zip を入れる
function Install-WezTermZip([string]$Sha256, [hashtable]$Build) {
    if (Get-Process wezterm-gui, wezterm-mux-server -ErrorAction SilentlyContinue) {
        throw 'WezTerm が開いているので入れ替えられない（WezTerm を全部閉じて、Windows Terminal か PowerShell からもう一度）'
    }
    $dir = Expand-ToNewDir $Build.file
    try {
        $gui = Get-ChildItem -LiteralPath $dir -Recurse -Filter 'wezterm-gui.exe' | Select-Object -First 1
        if (-not $gui) { throw "zip の中に wezterm-gui.exe が無い（$($Build.file)）" }
        $version = Split-Path -Leaf $gui.DirectoryName   # WezTerm-windows-20261129-230159-b65608c3
        if (Test-Path -LiteralPath $script:WezTermDir) { Remove-Item -LiteralPath $script:WezTermDir -Recurse -Force }
        New-Item -ItemType Directory -Force -Path (Split-Path $script:WezTermDir) | Out-Null
        Move-Item -LiteralPath $gui.DirectoryName -Destination $script:WezTermDir
    } finally {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
    # ユーザーの PATH に足す（wezterm.exe を端末から使えるように）
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (($userPath -split ';') -notcontains $script:WezTermDir) {
        [Environment]::SetEnvironmentVariable('Path', (@($userPath -split ';' | Where-Object { $_ }) + $script:WezTermDir) -join ';', 'User')
    }
    Update-ProcessPath
    Set-InstalledPin 'wezterm' $Sha256
    Write-Note "WezTerm $($version -replace '^WezTerm-windows-', '') を $script:WezTermDir に"
}

# 取っておいたもので、入れた版より古いものを消す。入れた版は記録だけ残す（zip は要らない）
function Remove-OldWezTermBuilds([hashtable]$Builds, [string]$Installed) {
    if (-not $Builds.ContainsKey($Installed)) { return }
    Remove-Item -LiteralPath $Builds[$Installed].file -Force -ErrorAction SilentlyContinue
    $cut = (ConvertTo-UtcDate $Builds[$Installed].updated)
    foreach ($k in @($Builds.Keys)) {
        if ((ConvertTo-UtcDate $Builds[$k].updated) -lt $cut) {
            Remove-Item -LiteralPath $Builds[$k].file -Force -ErrorAction SilentlyContinue
            $Builds.Remove($k)
        }
    }
    Write-JsonFile $script:WezTermBuilds $Builds
}

# setup-*.ps1: 無ければ今の nightly を入れる（別の方法で入っていればそのまま）
function Install-WezTerm {
    $installed = Get-InstalledPin 'wezterm'
    if ($installed -and (Test-Path (Join-Path $script:WezTermDir 'wezterm-gui.exe'))) { Write-Note 'WezTerm（入っている）'; return }
    foreach ($p in @((Join-Path $env:ProgramFiles 'WezTerm\wezterm-gui.exe'), (Join-Path $script:WezTermDir 'wezterm-gui.exe'))) {
        if (Test-Path -LiteralPath $p) {
            Write-Note ("WezTerm（$p に入っている。winget などで入れたものは update-*.ps1 では更新しない。" +
                'dotfiles で更新したいときは、それを消してから setup-*.ps1 -Only packages）')
            return
        }
    }
    Write-Step 'WezTerm nightly を入れる（GitHub の公式リリースの zip、sha256 を確かめる）'
    $s = Save-WezTermNightly
    Install-WezTermZip $s.latest $s.builds[$s.latest]
    Remove-OldWezTermBuilds $s.builds $s.latest
}

# update-*.ps1: 初めて見てから 7 日経ったビルドに更新する（dotfiles で入れたときだけ）
function Update-WezTermWithCooldown([switch]$DryRun) {
    $installed = Get-InstalledPin 'wezterm'
    if (-not $installed -or -not (Test-Path (Join-Path $script:WezTermDir 'wezterm-gui.exe'))) { return }
    $s = Save-WezTermNightly
    $limit = (Get-Date).ToUniversalTime().AddDays(-$script:CooldownDays)
    $ready = $s.builds.GetEnumerator() |
        Where-Object { $_.Key -ne $installed -and (ConvertTo-UtcDate $_.Value.seen) -le $limit } |
        Sort-Object { (ConvertTo-UtcDate $_.Value.updated) } -Descending | Select-Object -First 1
    if ($ready -and $s.builds.ContainsKey($installed) -and
        (ConvertTo-UtcDate $ready.Value.updated) -le (ConvertTo-UtcDate $s.builds[$installed].updated)) { $ready = $null }
    if ($ready) {
        Write-Step "WezTerm を $((ConvertTo-UtcDate $ready.Value.updated).ToLocalTime().ToString('yyyy-MM-dd')) のビルドに（見てから $script:CooldownDays 日以上）"
        if (-not $DryRun) {
            Install-WezTermZip $ready.Key $ready.Value
            Remove-OldWezTermBuilds $s.builds $ready.Key
        }
        return
    }
    $waiting = $s.builds.GetEnumerator() | Where-Object { $_.Key -ne $installed } |
        Sort-Object { (ConvertTo-UtcDate $_.Value.seen) } | Select-Object -First 1
    if ($waiting) {
        $at = (ConvertTo-UtcDate $waiting.Value.seen).ToLocalTime().AddDays($script:CooldownDays)
        Write-Note "WezTerm の新しいビルドは待ち（$($at.ToString('MM/dd HH:mm')) から）"
    } else {
        Write-Note 'WezTerm（そのまま）'
    }
}
