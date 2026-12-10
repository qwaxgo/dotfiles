# PowerShell 7 のプロファイル（dotfiles）。$PROFILE には windows/setup-*.ps1 が、これを読む 1 行だけを書く
# （$PROFILE は OneDrive の中にあることが多く、リンクにすると同期で壊れるため）。
#
# zsh（.zshrc・.zsh_plugins.txt）に合わせる: Emacs 風の行の編集、薄い 1 つの予測、↑↓ は打ちかけの文字を含む履歴、
# 履歴の共有、ls・ll は eza、Esc Esc で sudo、extract・clipcopy。
# rm・cp・cat などほかの標準の別名はそのまま（オプションは PowerShell の流儀）。
# 足りないツールは setup-*.ps1 が入れる（ここでは入れない。起動を遅くしないため）。

$global:DotfilesDir = Split-Path -Parent $PSScriptRoot

# ---------------------------------------------------------------- 入力（PSReadLine）
if (Get-Module -ListAvailable -Name PSReadLine) {
    Import-Module PSReadLine
    # 行の編集は Emacs 風（zsh・bash と同じ。Ctrl+A/E 行頭/行末、Ctrl+K/U 後ろ/前を消す、Ctrl+W 1 語消す、
    # Ctrl+Y 消したものを戻す、Ctrl+R 履歴の検索）。貼り付けは端末の Ctrl+Shift+V
    Set-PSReadLineOption -EditMode Emacs
    Set-PSReadLineOption -HistoryNoDuplicates
    Set-PSReadLineOption -HistorySaveStyle SaveIncrementally
    Set-PSReadLineOption -MaximumHistoryCount 10000   # zsh の HISTSIZE と同じ
    # 予測は打った後ろに薄く 1 つ（zsh-autosuggestions と同じ。→ か Ctrl+E で受け入れ、Alt+F で 1 語）。
    # 端末のときだけ（出力をリダイレクトしていると例外になる）
    if (-not [Console]::IsOutputRedirected) {
        Set-PSReadLineOption -PredictionSource History
        Set-PSReadLineOption -PredictionViewStyle InlineView
    }
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    Set-PSReadLineKeyHandler -Key Ctrl+d -Function DeleteCharOrExit
    # ↑↓: 打ちかけの文字を含む履歴を探す（zsh-history-substring-search と同じ。大文字小文字は区別しない。
    # 何も打っていなければふつうの前 / 次の履歴）。.zshrc の bindkey と同じ
    $global:DotfilesHistSearch = @{ Query = ''; Index = -1; Shown = $null; Count = -1 }
    function global:Invoke-DotfilesHistorySearch([int]$Direction) {
        $rl = [Microsoft.PowerShell.PSConsoleReadLine]
        $line = $null; $cursor = $null
        $rl::GetBufferState([ref]$line, [ref]$cursor)
        $items = $rl::GetHistoryItems()
        $st = $global:DotfilesHistSearch
        # 自分で打ち直した・コマンドを実行して履歴が増えた → 今の行を探す文字にして、いちばん新しい所から
        if ($line -cne $st.Shown -or $items.Count -ne $st.Count) {
            $st.Query = $line; $st.Index = $items.Count; $st.Count = $items.Count
        }
        $i = $st.Index
        while ($true) {
            $i += $Direction
            if ($i -lt 0) { return }
            if ($i -ge $items.Count) {
                # いちばん新しい所より先: 打ちかけの文字に戻す
                $st.Index = $items.Count; $st.Shown = $st.Query
                $rl::Replace(0, $line.Length, $st.Query); $rl::SetCursorPosition($st.Query.Length)
                return
            }
            $cmd = $items[$i].CommandLine
            if ($cmd -cne $line -and $cmd.IndexOf($st.Query, [StringComparison]::OrdinalIgnoreCase) -ge 0) { break }
        }
        $st.Index = $i; $st.Shown = $cmd
        $rl::Replace(0, $line.Length, $cmd); $rl::SetCursorPosition($cmd.Length)
    }
    Set-PSReadLineKeyHandler -Key UpArrow -BriefDescription 'history-substring-search-up' -ScriptBlock { Invoke-DotfilesHistorySearch -1 }
    Set-PSReadLineKeyHandler -Key DownArrow -BriefDescription 'history-substring-search-down' -ScriptBlock { Invoke-DotfilesHistorySearch 1 }

    # 履歴をほかの PowerShell と共有する（zsh の share_history と同じ）: プロンプトのたびに、ほかの PowerShell が
    # 履歴のファイルに足したコマンドを読み込む（自分のコマンドは飛ばす。読み込んだものはファイルに書き直さない）
    $global:DotfilesHistShare = @{
        Path = (Get-PSReadLineOption).HistorySavePath; Pos = 0L; Importing = $false
        Own = [Collections.Generic.Queue[string]]::new()
    }
    if (Test-Path -LiteralPath $global:DotfilesHistShare.Path) {
        $global:DotfilesHistShare.Pos = (Get-Item -LiteralPath $global:DotfilesHistShare.Path).Length
    }
    Set-PSReadLineOption -AddToHistoryHandler {
        param([string]$line)
        $s = $global:DotfilesHistShare
        if ($s.Importing) { return [Microsoft.PowerShell.AddToHistoryOption]::MemoryOnly }
        # 既定の判断（パスワード・トークンらしい行はファイルに書かない）はそのまま使う
        $opt = [Microsoft.PowerShell.PSConsoleReadLine]::GetDefaultAddToHistoryOption($line)
        if ($opt -eq [Microsoft.PowerShell.AddToHistoryOption]::MemoryAndFile) { $s.Own.Enqueue($line) }
        $opt
    }
    function global:Import-DotfilesSharedHistory {
        $s = $global:DotfilesHistShare
        if (-not $s -or -not (Test-Path -LiteralPath $s.Path)) { return }
        $len = (Get-Item -LiteralPath $s.Path).Length
        if ($len -lt $s.Pos) { $s.Pos = $len }
        if ($len -eq $s.Pos) { return }
        $fs = [IO.File]::Open($s.Path, 'Open', 'Read', 'ReadWrite')
        try {
            [void]$fs.Seek($s.Pos, 'Begin')
            $text = [IO.StreamReader]::new($fs, [Text.UTF8Encoding]::new($false)).ReadToEnd()
        } finally { $fs.Dispose() }
        $s.Pos = $len
        # 履歴のファイルは 1 行 1 コマンド。複数行のコマンドは、最後以外の行の終わりが `
        $others = [Collections.Generic.List[string]]::new()
        $buf = $null
        foreach ($l in ($text -split "`r?`n")) {
            if ($l -eq '' -and $null -eq $buf) { continue }
            if ($l.EndsWith('`')) {
                $part = $l.Substring(0, $l.Length - 1)
                $buf = if ($null -eq $buf) { $part } else { "$buf`n$part" }
                continue
            }
            $cmd = if ($null -eq $buf) { $l } else { "$buf`n$l" }
            $buf = $null
            if ($s.Own.Count -and $s.Own.Peek() -ceq $cmd) { [void]$s.Own.Dequeue() } else { $others.Add($cmd) }
        }
        if (-not $others.Count) { return }
        $s.Importing = $true
        Set-PSReadLineOption -HistorySaveStyle SaveNothing
        try { foreach ($c in $others) { [Microsoft.PowerShell.PSConsoleReadLine]::AddToHistory($c) } }
        finally { Set-PSReadLineOption -HistorySaveStyle SaveIncrementally; $s.Importing = $false }
    }
    # Esc を 2 回で行の頭に sudo（oh-my-zsh の sudo と同じ。Windows の sudo が有効なときだけ）
    if (Get-Command sudo.exe -ErrorAction SilentlyContinue) {
        Set-PSReadLineKeyHandler -Chord 'Escape,Escape' -BriefDescription 'sudo' -ScriptBlock {
            # 打ちかけの行に。空なら前のコマンドに付ける
            $line = $null; $cursor = $null
            [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
            if ($line) {
                if ($line -notmatch '^sudo ') { [Microsoft.PowerShell.PSConsoleReadLine]::Replace(0, $line.Length, "sudo $line") }
            } else {
                $last = Get-History -Count 1
                if ($last) { [Microsoft.PowerShell.PSConsoleReadLine]::Insert("sudo $($last.CommandLine)") }
            }
        }
    }
}

if (-not (Get-Command Import-DotfilesSharedHistory -ErrorAction SilentlyContinue)) { function global:Import-DotfilesSharedHistory { } }

# ---------------------------------------------------------------- 端末との連携
# WezTerm と Windows Terminal に、プロンプトの位置（OSC 133）といまのフォルダ（OSC 7 / OSC 9;9）を知らせる。
# WezTerm には、終わったコマンドと秒数（DOTFILES_CMD。長いコマンドが終わったら通知）も。
# zsh 側は .config/zsh/wezterm.zsh（同じ形）
$global:DotfilesTerm = if ($env:TERM_PROGRAM -eq 'WezTerm' -or $env:WEZTERM_PANE) { 'wezterm' } elseif ($env:WT_SESSION) { 'wt' } else { $null }

function global:Write-DotfilesPromptMarks {
    if (-not $global:DotfilesTerm) { return }
    $e = [char]27
    $h = Get-History -Count 1
    if ($h -and $h.Id -ne $global:DotfilesLastHistoryId) {
        $global:DotfilesLastHistoryId = $h.Id
        # $LASTEXITCODE は外部コマンドを実行したときしか変わらないので、前のプロンプトから変わったときだけ見る
        $exit = $global:LASTEXITCODE
        $status = if ($h.ExecutionStatus -ne 'Completed') { 1 }
        elseif ($exit -and $exit -ne $global:DotfilesPrevExit) { $exit }
        else { 0 }
        $global:DotfilesPrevExit = $exit
        [Console]::Write("$e]133;D;$status$([char]7)")
        if ($global:DotfilesTerm -eq 'wezterm') {
            $secs = [int]($h.EndExecutionTime - $h.StartExecutionTime).TotalSeconds
            $cmd = ($h.CommandLine -replace '[\x00-\x1f"\\]', ' ')
            if ($cmd.Length -gt 200) { $cmd = $cmd.Substring(0, 200) }
            $json = @{ cmd = $cmd; status = $status; secs = $secs } | ConvertTo-Json -Compress
            $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json))
            [Console]::Write("$e]1337;SetUserVar=DOTFILES_CMD=$b64$([char]7)")
        }
    }
    $loc = $executionContext.SessionState.Path.CurrentLocation
    if ($loc.Provider.Name -eq 'FileSystem') {
        if ($global:DotfilesTerm -eq 'wt') {
            [Console]::Write("$e]9;9;`"$($loc.ProviderPath)`"$([char]7)")
        } else {
            $url = ($loc.ProviderPath -replace '\\', '/') -replace '%', '%25' -replace ' ', '%20'
            [Console]::Write("$e]7;file://$env:COMPUTERNAME/$url$e\")
        }
    }
    [Console]::Write("$e]133;A$([char]7)")
}

if ($global:DotfilesTerm -and (Get-Module PSReadLine)) {
    # コマンドの出力の始まり
    Set-PSReadLineKeyHandler -Key Enter -ScriptBlock {
        [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
        [Console]::Write("$([char]27)]133;C$([char]7)")
    }
}

# ---------------------------------------------------------------- Nerd Font が無いとき（.zshrc と同じ）
# 職場で font の許可が無い（端末が Cascadia Mono）と、setup-*.ps1 が目印を置く。eza と starship はアイコンを使わない
$global:DotfilesNoNerdFont = Test-Path -LiteralPath (Join-Path $HOME '.config\dotfiles\no-nerd-font')

# ---------------------------------------------------------------- プロンプト（Starship。設定は dotfiles の .config/starship.toml）
if (Get-Command starship.exe -ErrorAction SilentlyContinue) {
    $env:STARSHIP_CONFIG = Join-Path $global:DotfilesDir '.config\starship.toml'
    if ($global:DotfilesNoNerdFont) {
        # starship.toml の「# nerd-font:」の値に替え、starship の no-nerd-font の設定を足したもの（starship.toml が変わったら作り直す）
        $plain = Join-Path $HOME '.config\dotfiles\starship-plain.toml'
        if (-not (Test-Path -LiteralPath $plain) -or
            (Get-Item -LiteralPath $plain).LastWriteTime -lt (Get-Item -LiteralPath $env:STARSHIP_CONFIG).LastWriteTime) {
            $text = @(Get-Content -LiteralPath $env:STARSHIP_CONFIG -Encoding utf8) -replace '^([a-z_]+) = .*# nerd-font: (.*)$', '$1 = $2'
            $text += @(& starship.exe preset no-nerd-font) -notmatch '^"\$schema"'
            [IO.File]::WriteAllLines($plain, [string[]]$text, [Text.UTF8Encoding]::new($false))
        }
        $env:STARSHIP_CONFIG = $plain
        Remove-Variable plain, text -ErrorAction SilentlyContinue
    }
    # starship が自分のプロンプトを描く前に呼ぶ関数（終了コードは starship が先に読んでいる）
    function global:Invoke-Starship-PreCommand { Write-DotfilesPromptMarks; Import-DotfilesSharedHistory }
    Invoke-Expression (& starship.exe init powershell)
} else {
    function global:prompt {
        Write-DotfilesPromptMarks; Import-DotfilesSharedHistory
        "PS $($executionContext.SessionState.Path.CurrentLocation)$('>' * ($nestedPromptLevel + 1)) "
    }
    Write-Host 'starship が無い: ~\.dotfiles\windows\setup-*.ps1 で入る' -ForegroundColor Yellow
}

# ---------------------------------------------------------------- zoxide（z・zi。zi の選択画面は fzf）
if (Get-Command zoxide.exe -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide.exe init powershell | Out-String) })
}

# ---------------------------------------------------------------- ls の代わりに eza（.zshrc と同じ）
# eza が出すのは文字なので、画面に出すときだけ eza にする。スクリプトの中・パイプの途中（ls | ...）・
# リダイレクトのときは標準の Get-ChildItem（オブジェクト）のまま動く
function global:Test-DotfilesEzaOutput([Management.Automation.InvocationInfo]$Inv) {
    -not $Inv.ScriptName -and $Inv.PipelineLength -le 1 -and -not [Console]::IsOutputRedirected
}
if (Get-Command eza.exe -ErrorAction SilentlyContinue) {
    $global:DotfilesEzaIcons = if ($global:DotfilesNoNerdFont) { '--icons=never' } else { '--icons=auto' }
    Remove-Item Alias:ls -Force -ErrorAction SilentlyContinue
    function global:ls {
        if (Test-DotfilesEzaOutput $MyInvocation) { eza.exe $global:DotfilesEzaIcons @args } else { Get-ChildItem @args }
    }
    function global:ll {
        if (Test-DotfilesEzaOutput $MyInvocation) { eza.exe -l $global:DotfilesEzaIcons --git @args } else { Get-ChildItem @args }
    }
}

# ---------------------------------------------------------------- oh-my-zsh の extract・clipboard の代わり
# extract <アーカイブ>: Windows 標準の tar（bsdtar）で zip・tar.gz・tar.xz などを今のフォルダに展開
function global:extract {
    foreach ($a in $args) { tar.exe -xf $a; if ($LASTEXITCODE -ne 0) { Write-Warning "展開できなかった: $a" } }
}
# clipcopy / clippaste（zsh と同じ名前）
Set-Alias -Name clipcopy -Value Set-Clipboard -Scope Global
Set-Alias -Name clippaste -Value Get-Clipboard -Scope Global

# ---------------------------------------------------------------- エディタ
if (Get-Command nvim.exe -ErrorAction SilentlyContinue) {
    $env:EDITOR = 'nvim'
    $env:VISUAL = 'nvim'
}

# ---------------------------------------------------------------- 文字コード
# PowerShell 7 の既定も UTF-8。リダイレクトや Out-File も UTF-8（BOM なし）に
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'
$PSDefaultParameterValues['Set-Content:Encoding'] = 'utf8'
$PSDefaultParameterValues['Add-Content:Encoding'] = 'utf8'

# マシンごとの設定（リポジトリには入れない）
$local = Join-Path $HOME '.config\powershell\local.ps1'
if (Test-Path -LiteralPath $local) { . $local }
Remove-Variable local
