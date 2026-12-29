# Zed（自宅は第三の予備。職場は Neovim が使えないときだけ。許可 zed）の設定
#
# .config/zed/settings.json の値を、Zed の設定（%APPDATA%\Zed\settings.json）に上書きで混ぜる（ほかの設定は残す）。
# シャドー AI・BYOAI にしないため AI の機能を全部切る（disable_ai・agent・編集の予測）。7 日待ちのため自動更新を切る
# （更新は update-*.ps1 の winget で）。利用状況の送信も切る。Zed を初めて開く前に書いておく
. (Join-Path $PSScriptRoot 'common.ps1')

function Get-ZedExe {
    foreach ($p in @(
            (Join-Path $env:LOCALAPPDATA 'Programs\Zed\Zed.exe')
            (Join-Path $env:ProgramFiles 'Zed\Zed.exe')
        )) {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    # 無いときは $null（StrictMode では $null.Source が失敗するので、見つかったときだけ読む）
    $cmd = Get-Command zed.exe, zed -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $cmd.Source }
}

function Set-ZedSettings {
    if (-not (Get-ZedExe)) { Write-Note 'zed: 飛ばす（Zed が入っていない）'; return }
    $path = Join-Path $env:APPDATA 'Zed\settings.json'
    $want = Read-JsonFile (Join-Path $script:Dotfiles '.config\zed\settings.json')
    $want.Remove('_comment')
    $s = $null
    if (Test-Path -LiteralPath $path) {
        # Zed の設定はコメント入りの JSON。PowerShell 7 の ConvertFrom-Json は読める（書くときコメントは消えるので退避）
        try { $s = Read-JsonFile $path } catch { Write-Warn "Zed の設定を読めない（$path）: 手で .config/zed/settings.json の値を足す"; return }
        New-Item -ItemType Directory -Force -Path $script:BackupDir | Out-Null
        Copy-Item -LiteralPath $path -Destination (Join-Path $script:BackupDir 'zed-settings.json')
    }
    if (-not $s) { $s = [ordered]@{} }
    $changed = $false
    foreach ($k in $want.Keys) {
        if (($s[$k] | ConvertTo-Json -Depth 10 -Compress) -ne ($want[$k] | ConvertTo-Json -Depth 10 -Compress)) { $s[$k] = $want[$k]; $changed = $true }
    }
    if ($changed) {
        Write-JsonFile $path $s
        Write-Note "Zed: AI・自動更新・送信を切った（$path）"
    } else {
        Write-Note 'Zed の設定（済み）'
    }
    Set-ZedKeymap
}

# キー: .config/zed/keymap.json（pridees/zed-vim-keymapping から AI を外し、LazyVim に足したキーを入れたもの）を
# そのまま置く。keymap は配列で混ぜられないので丸ごと置き換え、前のものは退避する
function Set-ZedKeymap {
    $src = Join-Path $script:Dotfiles '.config\zed\keymap.json'
    $path = Join-Path $env:APPDATA 'Zed\keymap.json'
    $want = [IO.File]::ReadAllText($src)
    if ((Test-Path -LiteralPath $path) -and [IO.File]::ReadAllText($path) -eq $want) { Write-Note 'Zed のキー（済み）'; return }
    if (Test-Path -LiteralPath $path) {
        New-Item -ItemType Directory -Force -Path $script:BackupDir | Out-Null
        Copy-Item -LiteralPath $path -Destination (Join-Path $script:BackupDir 'zed-keymap.json')
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
    [IO.File]::WriteAllText($path, $want, [Text.UTF8Encoding]::new($false))
    Write-Note "Zed のキー: LazyVim に近いキー（$path）"
}
