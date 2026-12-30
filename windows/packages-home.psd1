@{
    # 自宅の winget のアプリ（windows/setup-home.ps1 が入れ、windows/update-home.ps1 が 7 日待ってから更新する）。
    # 職場の一覧は packages-work.psd1（別のファイル。職場の入口はこのファイルを読まない）。
    #
    # Groups:   グループ名 → winget の ID
    # Default:  入れるグループ
    # Optional: -With で選んだときだけ入れるグループ（例: -With creative,games）
    #
    # 入れないもの: ランタイム類（VCRedist・.NET など。アプリが必要なときに入れる）
    #           Microsoft 365 と Microsoft のアプリ（Edge・Teams・Outlook・OneDrive・Copilot・Windows App。会社が管理している）
    # WezTerm（nightly）は winget ではなく lib/wezterm.ps1 が GitHub の公式リリースの zip で入れる（winget はハッシュが合わない）
    Groups   = @{
        # 端末・シェル・エディタ
        core      = @(
            'Microsoft.PowerShell'
            'Microsoft.WindowsTerminal'
            'Starship.Starship'
            'ajeetdsouza.zoxide'
            'junegunn.fzf'
            'BurntSushi.ripgrep.MSVC'
            'sharkdp.fd'
            'sharkdp.bat'
            'eza-community.eza'
            'JesseDuffield.lazygit'
            'Neovim.Neovim'
            'BrechtSanders.WinLibs.POSIX.UCRT'   # C コンパイラ（gcc）。Neovim の構文解析の部品（tree-sitter）を作る
            'Microsoft.VisualStudioCode'   # 予備のエディタ（設定と拡張は lib/vscode.ps1）
            'ZedIndustries.Zed'            # 第三の予備（設定は lib/zed.ps1）
            'Git.Git'
            'equalsraf.win32yank'          # WSL の Neovim のクリップボード
            'Microsoft.WSL'
        )
        # 自宅だけの CLI・ユーティリティ
        tools     = @(
            'GitHub.cli'
            '7zip.7zip'
            'voidtools.Everything'
            'TeraTermProject.teraterm'     # 端末（シリアル・SSH・Telnet）。職場と同じ（職場は許可 teraterm）
            'sakura-editor.sakura'         # サクラエディタ。職場と同じ（許可 sakura）
            'DuckDB.cli'                   # DuckDB（CSV・Parquet を SQL で）。職場と同じ（許可 duckdb）
            'zarunbal.LogExpert'           # ログの閲覧（tail・絞り込み・色付け）。職場と同じ（許可 logexpert）
            'CrystalDewWorld.CrystalDiskInfo.ShizukuEdition'   # ディスクの健康状態
        )
        # ファイル転送と SSH の鍵。WinSSH-Pageant は Windows の ssh-agent を Pageant として見せ、
        # WinSCP・PuTTY 系がその鍵を使えるようにする（lib/ssh.ps1 がサインイン時の起動を確かめる）
        ssh       = @(
            'WinSCP.WinSCP'
            'NathanBeals.WinSSH-Pageant'
        )
        powertoys = @(
            'Microsoft.PowerToys'
        )
        # 開発（自宅）
        dev       = @(
            'GitHub.GitHubDesktop'
            'DenoLand.Deno'
            'SUSE.RancherDesktop'
            'Anthropic.ClaudeCode'
            'Anthropic.Claude'
            'OpenAI.ChatGPT'
            'ElementLabs.LMStudio'
            'ElementLabs.Bionic'
            'Ollama.Ollama'
            'Comfy.ComfyUI-Desktop'
            'Tailscale.Tailscale'
        )
        # ブラウザ・連絡・ユーティリティ・メディア（自宅）
        apps      = @(
            'Vivaldi.Vivaldi'
            'Ablaze.Floorp'
            'Discord.Discord'
            'SlackTechnologies.Slack'
            'Zoom.Zoom.EXE'
            'Google.JapaneseIME'
            'Mega.MEGASync'
            'Malwarebytes.Malwarebytes'
            'VideoLAN.VLC'
            'nomacs.nomacs'
        )
        # ドライバー（自宅のこの PC の周辺機器）
        drivers   = @(
            'Wacom.WacomTabletDriver'
            'Datronicsoft.SpacedeskDriver.Server'
            'Nvidia.PhysX'
        )
        # ここから下は -With で選ぶ
        creative  = @(
            'BlenderFoundation.Blender'
            'Canva.Affinity'
            'Celsys.ClipStudioPaint'
            'pixivInc.VRoidStudio'
            'JannisX11.Blockbench'
            'OBSProject.OBSStudio'
            'HandBrake.HandBrake'
            'Audacity.Audacity'
            'Gyan.FFmpeg'
            'yt-dlp.yt-dlp'
            'yt-dlp.FFmpeg'
        )
        games     = @(
            'Valve.Steam'
            'Overwolf.CurseForge'
            'HypixelStudios.Hytale'
            'Niko1221.Strata'
        )
        # 特定の機器が要るもの。Nahimic（A-Volute の音響ソフト）もハードウェア依存なので一覧に入れない
        # （対応する PC で、メーカーの音声ドライバーと一緒に入る）
        hardware  = @(
            'NZXT.CAM'
            'Yamaha.SteinbergUSBDriver'
        )
    }

    # 機器に合わせて入れる: ID → 要る GPU・CPU（'gpu:nvidia' 'gpu:amd' 'gpu:intel' 'cpu:amd' 'cpu:intel' 'usb:nzxt'）。
    # 無い機器では飛ばす。'a|b' はどれか 1 つ、配列は全部（lib/winget.ps1 の Get-HardwareTags）
    Requires = @{
        'Nvidia.PhysX' = 'gpu:nvidia'
        'NZXT.CAM'     = 'usb:nzxt'
    }

    Default  = @('core', 'ssh', 'tools', 'powertoys', 'dev', 'apps', 'drivers')

    Optional = @('creative', 'games', 'hardware')
}
