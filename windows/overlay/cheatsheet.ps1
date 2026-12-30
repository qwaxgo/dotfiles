<#
.SYNOPSIS
  キーの一覧を透かしで出す常駐スクリプト（docs/cheatsheet-plan.md の K4 の簡易版。今は WezTerm の分だけ）

.DESCRIPTION
  Ctrl+Alt+/ で出す / もう一度で消す。窓は半透明・最前面で、クリックは下の窓に通り抜け、フォーカスも取らない。
  中身は docs/keybindings.md の「WezTerm」の表を、起動のたびに読む（表を直せば、次の起動から反映される）。
  追加のソフトは使わない（Windows PowerShell 5.1 と WPF）。起動と自動起動の登録は setup-home.ps1 -Only cheatsheet。
  -Snapshot <png> は、常駐せずに見た目を画像に書き出して終わる（確認用）。
#>
[CmdletBinding()]
param([string]$Snapshot)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$logDir = Join-Path $env:LOCALAPPDATA 'dotfiles'
$log = Join-Path $logDir 'cheatsheet.log'
function Write-Log([string]$Message) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
    Set-Content -LiteralPath $log -Encoding UTF8 -Value ("{0} {1}" -f (Get-Date -Format s), $Message)
}

# 見出し（## WezTerm と、その下の ### Leader）の表を読んで、@{ Title; Items = @(@{Key; Text}) } の一覧にする
function Read-Sheet([string]$Path) {
    $sections = New-Object System.Collections.ArrayList
    $current = $null
    $inside = $false
    foreach ($line in Get-Content -LiteralPath $Path -Encoding UTF8) {
        if ($line -match '^## ') { $inside = $line -eq '## WezTerm' }
        if (-not $inside) { continue }
        if ($line -match '^##+ (.+)$') {
            $current = @{ Title = $Matches[1]; Items = (New-Object System.Collections.ArrayList) }
            [void]$sections.Add($current)
            continue
        }
        if ($line -notmatch '^\|' -or $line -match '^\|[-| ]+$') { continue }
        # 表の中の \| は区切りではなく文字の |
        $cells = @($line.Replace('\|', [string][char]1).Trim('|').Split('|') | ForEach-Object {
                ($_.Replace([string][char]1, '|') -replace '`', '' -replace '（[^（）]*）', '').Trim()
            })
        if ($cells[0] -eq 'キー') { continue }
        # 2 列の表と、「キー・動き・空き・キー・動き」の表
        foreach ($i in 0, 3) {
            if ($i + 1 -lt $cells.Count -and $cells[$i]) {
                [void]$current.Items.Add(@{ Key = $cells[$i]; Text = $cells[$i + 1] })
            }
        }
    }
    $sections
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$sheetPath = Join-Path $PSScriptRoot '..\..\docs\keybindings.md'
$sections = @(Read-Sheet $sheetPath)
if (-not $sections.Count) { Write-Log "$sheetPath に WezTerm の表が無い"; exit 1 }

$brush = { param($hex) [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }
# 配色は Catppuccin Mocha（端末と同じ）
$textColor = & $brush '#CDD6F4'
$keyColor = & $brush '#F9E2AF'
$titleColor = & $brush '#89B4FA'

function New-Text([string]$Value, $Color, [double]$Size) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $Value
    $t.Foreground = $Color
    $t.FontSize = $Size
    $t.FontFamily = 'Consolas, Yu Gothic UI'
    $t.Margin = '0,1,14,1'
    $t
}

$panel = New-Object Windows.Controls.StackPanel
$panel.Orientation = 'Horizontal'
foreach ($s in $sections) {
    # 1 列は 24 行まで。多い表は列を分ける
    $perColumn = 24
    for ($start = 0; $start -lt $s.Items.Count; $start += $perColumn) {
        $column = New-Object Windows.Controls.StackPanel
        $column.Margin = '14,0,14,0'
        $title = if ($start) { ' ' } else { $s.Title }
        [void]$column.Children.Add((New-Text $title $titleColor 18))
        $grid = New-Object Windows.Controls.Grid
        foreach ($width in 'Auto', 'Auto') {
            $c = New-Object Windows.Controls.ColumnDefinition
            $c.Width = $width
            $grid.ColumnDefinitions.Add($c)
        }
        $end = [Math]::Min($start + $perColumn, $s.Items.Count)
        for ($i = $start; $i -lt $end; $i++) {
            $row = New-Object Windows.Controls.RowDefinition
            $row.Height = 'Auto'
            $grid.RowDefinitions.Add($row)
            $key = New-Text $s.Items[$i].Key $keyColor 14
            $value = New-Text $s.Items[$i].Text $textColor 14
            [Windows.Controls.Grid]::SetRow($key, $i - $start)
            [Windows.Controls.Grid]::SetRow($value, $i - $start)
            [Windows.Controls.Grid]::SetColumn($value, 1)
            [void]$grid.Children.Add($key)
            [void]$grid.Children.Add($value)
        }
        [void]$column.Children.Add($grid)
        [void]$panel.Children.Add($column)
    }
}

$content = New-Object Windows.Controls.StackPanel
[void]$content.Children.Add((New-Text 'WezTerm  （Ctrl+Alt+/ で閉じる）' $textColor 16))
[void]$content.Children.Add($panel)

$border = New-Object Windows.Controls.Border
$border.Background = & $brush '#D91E1E2E'   # 不透明度 85%
$border.CornerRadius = 12
$border.Padding = '18,14,18,14'
$border.HorizontalAlignment = 'Center'
$border.VerticalAlignment = 'Center'
$border.Child = $content

if ($Snapshot) {
    $border.Measure([Windows.Size]::new([double]::PositiveInfinity, [double]::PositiveInfinity))
    $size = $border.DesiredSize
    $border.Arrange([Windows.Rect]::new($size))
    $bitmap = [Windows.Media.Imaging.RenderTargetBitmap]::new([int]$size.Width, [int]$size.Height, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($border)
    $encoder = [Windows.Media.Imaging.PngBitmapEncoder]::new()
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $stream = [IO.File]::Create($Snapshot)
    try { $encoder.Save($stream) } finally { $stream.Dispose() }
    "$([int]$size.Width)x$([int]$size.Height)"
    return
}

# 二重に常駐しない
$created = $false
$mutex = [Threading.Mutex]::new($true, 'Local\dotfiles-cheatsheet', [ref]$created)
if (-not $created) { exit 0 }

Add-Type -Namespace Dotfiles -Name Native -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr hWnd, int id, uint modifiers, uint vk);
[DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hWnd, int index);
[DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr hWnd, int index, int value);
'@

# 画面に収まらないときは縮める
$view = New-Object Windows.Controls.Viewbox
$view.StretchDirection = 'DownOnly'
$view.Child = $border

$area = [Windows.SystemParameters]::WorkArea
$window = New-Object Windows.Window
$window.Title = 'dotfiles cheatsheet'
$window.WindowStyle = 'None'
$window.AllowsTransparency = $true
$window.Background = [Windows.Media.Brushes]::Transparent
$window.Topmost = $true
$window.ShowInTaskbar = $false
$window.ShowActivated = $false
$window.Left = $area.Left
$window.Top = $area.Top
$window.Width = $area.Width
$window.Height = $area.Height
$window.Content = $view

$handle = [Windows.Interop.WindowInteropHelper]::new($window).EnsureHandle()
# GWL_EXSTYLE に WS_EX_TRANSPARENT（クリックが通る）・WS_EX_TOOLWINDOW・WS_EX_NOACTIVATE
$style = [Dotfiles.Native]::GetWindowLong($handle, -20)
[void][Dotfiles.Native]::SetWindowLong($handle, -20, $style -bor 0x20 -bor 0x80 -bor 0x08000000)

# MOD_ALT | MOD_CONTROL | MOD_NOREPEAT、VK_OEM_2（US 配列の /）
if (-not [Dotfiles.Native]::RegisterHotKey($handle, 1, 0x4003, 0xBF)) {
    Write-Log 'Ctrl+Alt+/ を登録できない（ほかのソフトが使っている）'
    exit 1
}
[Windows.Interop.HwndSource]::FromHwnd($handle).AddHook([Windows.Interop.HwndSourceHook] {
        param($hwnd, $message, $wParam, $lParam, [ref]$handled)
        if ($message -eq 0x0312) {
            if ($window.IsVisible) { $window.Hide() } else { $window.Show() }
            $handled.Value = $true
        }
        [IntPtr]::Zero
    })

Write-Log '常駐した（Ctrl+Alt+/）'
[Windows.Threading.Dispatcher]::Run()
