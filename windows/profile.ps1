# PowerShell 7 のプロファイル（dotfiles）。$PROFILE には windows/setup-*.ps1 が、これを読む 1 行だけを書く
# （$PROFILE は OneDrive の中にあることが多く、リンクにすると同期で壊れるため）。
#
# zsh（.zshrc・.zsh_plugins.txt）に合わせる: ls・ll は eza、↑↓ は履歴の探索、Esc Esc で sudo、extract・clipcopy。
# rm・cp・cat などほかの標準の別名はそのまま（オプションは PowerShell の流儀）。
# 足りないツールは setup-*.ps1 が入れる（ここでは入れない。起動を遅くしないため）。

$global:DotfilesDir = Split-Path -Parent $PSScriptRoot

# ---------------------------------------------------------------- 入力（PSReadLine）
if (Get-Module -ListAvailable -Name PSReadLine) {
    Import-Module PSReadLine
    Set-PSReadLineOption -EditMode Windows
    Set-PSReadLineOption -HistoryNoDuplicates
    Set-PSReadLineOption -HistorySaveStyle SaveIncrementally
    # 予測の表示は端末のときだけ（出力をリダイレクトしていると例外になる）
    if (-not [Console]::IsOutputRedirected) {
        Set-PSReadLineOption -PredictionSource History
        Set-PSReadLineOption -PredictionViewStyle ListView
    }
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    Set-PSReadLineKeyHandler -Key Ctrl+d -Function DeleteCharOrExit
    Set-PSReadLineKeyHandler -Key Ctrl+z -Function Undo
    # 履歴（zsh の HISTSIZE と同じ 10000 件）。↑↓ は打ちかけの文字で始まる履歴だけを探す
    # （zsh の history-substring-search の代わり。予測の一覧が出ているときは一覧の中を動く）。
    # 文字列のどこかに含む履歴を探すのは Ctrl+R（打つたびに絞り込む。もう一度 Ctrl+R で次）
    Set-PSReadLineOption -MaximumHistoryCount 10000
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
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

# ---------------------------------------------------------------- プロンプト（Starship。設定は dotfiles の .config/starship.toml）
if (Get-Command starship.exe -ErrorAction SilentlyContinue) {
    $env:STARSHIP_CONFIG = Join-Path $global:DotfilesDir '.config\starship.toml'
    # starship が自分のプロンプトを描く前に呼ぶ関数（終了コードは starship が先に読んでいる）
    function global:Invoke-Starship-PreCommand { Write-DotfilesPromptMarks }
    Invoke-Expression (& starship.exe init powershell)
} else {
    function global:prompt {
        Write-DotfilesPromptMarks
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
    Remove-Item Alias:ls -Force -ErrorAction SilentlyContinue
    function global:ls {
        if (Test-DotfilesEzaOutput $MyInvocation) { eza.exe --icons=auto @args } else { Get-ChildItem @args }
    }
    function global:ll {
        if (Test-DotfilesEzaOutput $MyInvocation) { eza.exe -l --icons=auto --git @args } else { Get-ChildItem @args }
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
