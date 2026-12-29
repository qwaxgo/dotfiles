# VS Code（予備のエディタ。許可 vscode）の設定・キー・拡張。
# サプライチェーン対策: 拡張は pins/vscode-extensions.json の版（公開から 7 日経ったもの）を指定して入れ、
# 自動更新を切る。本体は winget で入れ、update-*.ps1 が 7 日待ってから上げる（VS Code 自身の更新は切る）。
# 職場では送信と、許可の無い AI（組み込みの Copilot を含む）を切り、拡張は 1 つずつ許可があるものだけ。
# 許可の無い拡張が入っていても消さない（知らせるだけ）
. (Join-Path $PSScriptRoot 'common.ps1')

function Get-CodeCli {
    foreach ($p in @(
            (Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\bin\code.cmd')
            (Join-Path $env:ProgramFiles 'Microsoft VS Code\bin\code.cmd')
        )) {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    $cmd = Get-Command code.cmd -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $cmd.Source }
}

function Test-WorkProfile { (Get-DotfilesProfile).profile -eq 'work' }

# この PC に入れる拡張: ID → 版。順番は pack の中身が先（親が最新を取ってこないように）
function Get-WantedExtensions {
    $pins = (Read-JsonFile (Join-Path $script:Dotfiles 'pins\vscode-extensions.json')).extensions
    $nvim = Test-NvimAllowed
    $isAllowed = { param($e) -not (@($e.allow) | Where-Object { -not (Test-Allowed $_) }) }
    $wanted = [ordered]@{}
    foreach ($id in ($pins.Keys | Sort-Object)) {
        $e = $pins[$id]
        $when = if ($e.ContainsKey('when')) { $e.when } else { '' }
        if ($when -eq 'pack') { continue }
        if ($when -eq 'nvim' -and -not $nvim) { continue }
        # VSCodeVim は職場で Neovim が使えないときだけ（自宅は vscode-neovim）
        if ($when -eq 'no-nvim' -and ($nvim -or -not (Test-WorkProfile))) { continue }
        if (-not (& $isAllowed $e)) { continue }
        $packs = if ($e.ContainsKey('pack')) { @($e.pack) } else { @() }
        $blocked = @($packs | Where-Object { -not $pins.ContainsKey($_) -or -not $pins[$_].ContainsKey('version') -or -not (& $isAllowed $pins[$_]) })
        if ($blocked.Count) { Write-Warn "$id は飛ばす（一緒に入る $($blocked -join ', ') の許可か版の固定が無い）"; continue }
        if (-not $e.ContainsKey('version')) { Write-Warn "$id は版が固定されていない（scripts/cooldown.lua bump vscode）"; continue }
        foreach ($p in $packs) { $wanted[$p] = $pins[$p].version }
        $wanted[$id] = $e.version
    }
    $wanted
}

function Install-VsCodeExtensions {
    $code = Get-CodeCli
    $have = @{}
    foreach ($line in @(& $code --list-extensions --show-versions 2>$null)) {
        if ($line -match '^([^@\s]+)@(\S+)$') { $have[$Matches[1].ToLowerInvariant()] = $Matches[2] }
    }
    $wanted = Get-WantedExtensions
    # ウイルス対策ソフトや会社のプロキシが HTTPS を検査する PC では、Node は Windows の証明書ストアを見ないと
    # 「unable to verify the first certificate」になる。証明書の確認は切らず、この間だけストアも使う
    $nodeOptions = $env:NODE_OPTIONS
    $env:NODE_OPTIONS = "$nodeOptions --use-system-ca".Trim()
    try {
        foreach ($id in $wanted.Keys) {
            if ($have[$id] -eq $wanted[$id]) { Write-Note "$id $($wanted[$id])（入っている）"; continue }
            Write-Step "code --install-extension $id@$($wanted[$id])"
            $out = & $code --install-extension "$id@$($wanted[$id])" --force 2>&1
            if ($LASTEXITCODE -ne 0) {
                Write-Warn "$id が入らなかった"
                $out | Select-Object -Last 3 | ForEach-Object { Write-Host "     $_" }
            }
        }
    } finally { $env:NODE_OPTIONS = $nodeOptions }
    if (Test-WorkProfile) {
        $extra = @($have.Keys | Where-Object { -not $wanted.Contains($_) })
        if ($extra.Count) { Write-Warn "許可の一覧に無い拡張が入っている（消さないので、確かめて手で外す）: $($extra -join ', ')" }
    }
}

# 上書きで混ぜる（ほかの設定は残す）。前の設定は ~/.dotfiles-backup に
function Set-VsCodeSettings {
    $path = Join-Path $env:APPDATA 'Code\User\settings.json'
    $want = [ordered]@{
        'update.mode'                 = 'none'
        'extensions.autoUpdate'       = $false
        'extensions.autoCheckUpdates' = $false
    }
    if (Test-WorkProfile) {
        $want['telemetry.telemetryLevel'] = 'off'
        # 組み込みの AI（Copilot）は会社が決めた AI ではない
        $want['chat.disableAIFeatures'] = $true
    }
    $wanted = Get-WantedExtensions
    if ($wanted.Contains('asvetliakov.vscode-neovim')) {
        $nvim = Get-Command nvim.exe -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($nvim) { $want['vscode-neovim.neovimExecutablePaths.win32'] = $nvim.Source }
        $want['extensions.experimental.affinity'] = @{ 'asvetliakov.vscode-neovim' = 1 }
    }
    $keys = Read-JsonFile (Join-Path $script:Dotfiles '.config\vscode\generated-keys.json')
    if ($wanted.Contains('vscodevim.vim')) {
        foreach ($k in 'vim.leader', 'vim.normalModeKeyBindingsNonRecursive', 'vim.visualModeKeyBindingsNonRecursive') { $want[$k] = $keys[$k] }
    }
    if ($wanted.Contains('vspacecode.whichkey')) { $want['whichkey.bindings'] = $keys['whichkey.bindings'] }

    $s = $null
    if (Test-Path -LiteralPath $path) {
        try { $s = Read-JsonFile $path } catch { Write-Warn "VS Code の設定を読めない（$path）: 自動更新などを手で切る"; return }
    }
    if (-not $s) { $s = [ordered]@{} }
    $changed = $false
    foreach ($k in $want.Keys) {
        if (($s[$k] | ConvertTo-Json -Depth 32 -Compress) -ne ($want[$k] | ConvertTo-Json -Depth 32 -Compress)) { $s[$k] = $want[$k]; $changed = $true }
    }
    if (-not $changed) { Write-Note 'VS Code の設定（済み）'; return }
    if (Test-Path -LiteralPath $path) {
        New-Item -ItemType Directory -Force -Path $script:BackupDir | Out-Null
        Copy-Item -LiteralPath $path -Destination (Join-Path $script:BackupDir 'vscode-settings.json')
    }
    Write-JsonFile $path $s
    Write-Note "VS Code の設定: $path"
}

# keybindings.json は配列なので丸ごと置き換え、前のものは退避する
function Set-VsCodeKeybindings {
    $src = Join-Path $script:Dotfiles 'windows\vscode\keybindings.json'
    $path = Join-Path $env:APPDATA 'Code\User\keybindings.json'
    $want = [IO.File]::ReadAllText($src)
    if ((Test-Path -LiteralPath $path) -and [IO.File]::ReadAllText($path) -eq $want) { Write-Note 'VS Code のキー（済み）'; return }
    if (Test-Path -LiteralPath $path) {
        New-Item -ItemType Directory -Force -Path $script:BackupDir | Out-Null
        Copy-Item -LiteralPath $path -Destination (Join-Path $script:BackupDir 'vscode-keybindings.json')
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
    [IO.File]::WriteAllText($path, $want, [Text.UTF8Encoding]::new($false))
    Write-Note "VS Code のキー: $path"
}
