# CapsLock（単独で Esc、押したままで Ctrl）と PowerToys の設定
#
# CapsLock は使えるものから順に（どれも同じキー配置になるように）:
#   1. kanata（.config/kanata/kanata.kbd。Linux と同じ設定）          … 自宅の既定。職場は allow に kanata
#   2. PowerToys の Keyboard Manager（0.102 からの「単独で押したとき」） … kanata が使えず PowerToys が使えるとき
#   3. Scancode Map（Windows の標準。CapsLock → Ctrl だけ。管理者）     … setup-*.ps1 -Only capslock-admin
#   4. Keychron のファームウェア（LCTL_T(KC_ESC)）                      … docs/work-fallbacks.md
. (Join-Path $PSScriptRoot 'common.ps1')

$script:KanataDir = Join-Path $script:StateDir 'kanata'
$script:KanataExe = Join-Path $script:KanataDir 'kanata.exe'
$script:KanataCfg = Join-Path $script:Dotfiles '.config\kanata\kanata.kbd'
$script:RunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

function Install-Kanata([switch]$Force) {
    $pin = Get-ReleasePin 'kanata'
    if (-not $Force -and (Test-Path -LiteralPath $script:KanataExe) -and (Get-InstalledPin 'kanata') -eq $pin.tag) {
        Write-Note "kanata $($pin.tag)（入っている）"
    } else {
        Write-Step "kanata $($pin.tag) を入れる"
        $dl = Join-Path ([IO.Path]::GetTempPath()) ("dotfiles-dl-" + [guid]::NewGuid().ToString('N'))
        $zip = Get-PinnedAsset 'kanata' 'windows-x64' $dl
        $dir = Expand-ToNewDir $zip
        try {
            # GUI 版（タスクトレイに常駐、黒い窓を出さない）。cmd_allowed（設定からコマンドを実行できる版）は使わない
            $exe = Get-ChildItem -LiteralPath $dir -Recurse -Filter 'kanata_windows_gui_winIOv2_x64.exe' | Select-Object -First 1
            if (-not $exe) { throw 'zip の中に kanata_windows_gui_winIOv2_x64.exe が無い' }
            Get-Process kanata -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $script:KanataExe } | Stop-Process -Force
            New-Item -ItemType Directory -Force -Path $script:KanataDir | Out-Null
            Copy-Item -LiteralPath $exe.FullName -Destination $script:KanataExe -Force
            Set-InstalledPin 'kanata' $pin.tag
        } finally {
            Remove-Item -LiteralPath $dir, $dl -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    # GUI 版は & で呼ぶと終わりを待たず $LASTEXITCODE も入らないので、Start-Process で待つ
    $check = Start-Process -FilePath $script:KanataExe -ArgumentList '--check', '--cfg', "`"$script:KanataCfg`"" -WindowStyle Hidden -Wait -PassThru
    if ($check.ExitCode -ne 0) { throw "kanata の設定に誤り（終了コード $($check.ExitCode)）: $script:KanataCfg" }
    # サインインしたら起動（管理者の窓の中では効かない: Windows の決まり）
    Set-ItemProperty -Path $script:RunKey -Name 'kanata (dotfiles)' -Value "`"$script:KanataExe`" --cfg `"$script:KanataCfg`""
    if (-not (Get-Process kanata -ErrorAction SilentlyContinue)) {
        Start-Process -FilePath $script:KanataExe -ArgumentList '--cfg', "`"$script:KanataCfg`"" -WindowStyle Hidden
    }
    Write-Note 'kanata: CapsLock = 単独で Esc / 押したままで Ctrl（サインイン時に起動）'
}

# ---------------------------------------------------------------- PowerToys
function Get-PowerToysSettingsDir { Join-Path $env:LOCALAPPDATA 'Microsoft\PowerToys' }

function Test-PowerToysInstalled {
    (Test-Path (Join-Path $env:LOCALAPPDATA 'PowerToys\PowerToys.exe')) -or (Test-Path (Join-Path $env:ProgramFiles 'PowerToys\PowerToys.exe'))
}

function Edit-PowerToysModule([string]$Module, [scriptblock]$Edit) {
    $path = Join-Path (Get-PowerToysSettingsDir) "$Module\settings.json"
    $s = Read-JsonFile $path
    if (-not $s) { Write-Warn "PowerToys の $Module の設定がまだ無い（PowerToys を一度開いてから、もう一度）"; return }
    & $Edit $s
    Write-JsonFile $path $s
}

# キーの兼ね合い（docs/keybindings.md）:
#   - Find My Mouse: 既定の「左 Ctrl を 2 回」は、Ctrl を多く使う Neovim・端末で誤って出るので、Win+Shift+F に
#   - Peek（Ctrl+Space）: エクスプローラーとデスクトップでしか反応しないので、WezTerm の Leader とぶつからない
#   - PowerToys Run（Alt+Space）・コマンド パレット（Win+Alt+Space）: 端末では使っていないキー
function Set-PowerToysSettings {
    if (-not (Test-PowerToysInstalled)) { Write-Warn 'PowerToys が入っていない'; return }
    Edit-PowerToysModule 'FindMyMouse' {
        param($s)
        $s.properties.activation_method = @{ value = 3 }   # 3 = ショートカット（FindMyMouse.h の enum）
        $s.properties.activation_shortcut = [ordered]@{ win = $true; ctrl = $false; alt = $false; shift = $true; code = 70; key = '' }
    }
    Write-Note 'PowerToys: Find My Mouse を Win+Shift+F に'
    # 職場: シャドー AI・BYOAI にしないため、AI を使う「高度な貼り付け」（Advanced Paste）を機能ごと止める
    if ((Get-DotfilesProfile).profile -eq 'work') {
        $general = Join-Path (Get-PowerToysSettingsDir) 'settings.json'
        $g = Read-JsonFile $general
        if (-not $g -or -not $g.ContainsKey('enabled')) {
            Write-Warn 'PowerToys の設定がまだ無い: PowerToys を一度開いてから setup-work.ps1 -Only powertoys（高度な貼り付けを止める）'
        } elseif ($g.enabled['AdvancedPaste'] -ne $false) {
            $g.enabled['AdvancedPaste'] = $false
            Write-JsonFile $general $g
            Write-Note 'PowerToys: 高度な貼り付け（AI）を止めた。PowerToys を開き直すと効く'
        }
    }
}

# kanata が使えないときの CapsLock（PowerToys 0.102 以降の Keyboard Manager）。
# 単独 → Esc は「alone」条件（PR microsoft/PowerToys#49136）。押したまま → Ctrl は普通の割り当て
function Set-PowerToysCapsLock {
    if (-not (Test-PowerToysInstalled)) { Write-Warn 'PowerToys が入っていない'; return }
    $dir = Join-Path (Get-PowerToysSettingsDir) 'Keyboard Manager'
    $path = Join-Path $dir 'default.json'
    $cfg = Read-JsonFile $path
    if (-not $cfg) {
        $cfg = [ordered]@{
            remapKeys            = [ordered]@{ inProcess = @() }
            remapKeysToText      = [ordered]@{ inProcess = @() }
            remapShortcuts       = [ordered]@{ global = @(); appSpecific = @() }
            remapShortcutsToText = [ordered]@{ global = @(); appSpecific = @() }
        }
    }
    # VK 20 = CapsLock、162 = 左 Ctrl、27 = Esc
    $keep = @($cfg.remapKeys.inProcess | Where-Object { $_.originalKeys -ne '20' })
    $cfg.remapKeys.inProcess = $keep + @(
        [ordered]@{ originalKeys = '20'; newRemapKeys = '162' }
        [ordered]@{ originalKeys = '20'; newRemapKeys = '27'; condition = 'alone' }
    )
    Write-JsonFile $path $cfg
    $main = Join-Path (Get-PowerToysSettingsDir) 'settings.json'
    $m = Read-JsonFile $main
    if ($m -and -not $m.enabled['Keyboard Manager']) {
        $m.enabled['Keyboard Manager'] = $true
        Write-JsonFile $main $m
        Write-Note 'PowerToys: Keyboard Manager を有効に（PowerToys を開き直すと効く）'
    }
    Write-Note 'PowerToys Keyboard Manager: CapsLock = 単独で Esc / 押したままで Ctrl'
}

# Windows の標準だけで（管理者・再起動が要る）: CapsLock → 左 Ctrl。単独で Esc にはならない
function Set-ScancodeCapsLock {
    if (-not (Test-Admin)) { throw '管理者の PowerShell で実行する（setup-*.ps1 -Only capslock-admin）' }
    # ヘッダ 8 バイト、件数 2（割り当て 1 + 終わり）、0x001D（左 Ctrl）← 0x003A（CapsLock）、終わり
    [byte[]]$map = 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0x1D, 0, 0x3A, 0, 0, 0, 0, 0
    Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Keyboard Layout' -Name 'Scancode Map' -Value $map -Type Binary
    Write-Note 'Scancode Map: CapsLock → 左 Ctrl（再起動すると効く。戻すときは値 Scancode Map を消す）'
}

function Set-CapsLock {
    if (Test-Allowed 'kanata') {
        Install-Kanata
    } elseif ((Test-Allowed 'powertoys') -and (Test-PowerToysInstalled)) {
        Set-PowerToysCapsLock
    } else {
        Write-Warn 'CapsLock: kanata も PowerToys も使えない。管理者で setup-*.ps1 -Only capslock-admin（CapsLock → Ctrl だけ）か、Keychron の設定（docs/work-fallbacks.md）'
    }
}
