@{
    # winget で入れるアプリ（windows/setup.ps1 が入れ、windows/update.ps1 が 7 日待ってから更新する）。
    #
    # Groups:   グループ名 → winget の ID
    # Profiles: プロファイルごとに入れるグループ（-Profile Home / Work）
    # Optional: -With で選んだときだけ入れるグループ（例: -With creative,games）
    # Allow:    職場では許可されたものだけ入れる ID → 許可の名前（~/.config/dotfiles/profile.json の allow）。
    #           許可が出ないときの代わり: docs/work-fallbacks.md
    #
    # 入れないもの: VS Code（別に入れる）、ランタイム類（VCRedist・.NET など。アプリが必要なときに入れる）
    Groups   = @{
        # 端末・シェル・CLI（自宅・職場の両方）
        core      = @(
            'Microsoft.PowerShell'
            'Microsoft.WindowsTerminal'
            'wez.wezterm.nightly'          # 安定版は 2024-02 から出ていないので nightly
            'Starship.Starship'
            'ajeetdsouza.zoxide'
            'junegunn.fzf'
            'BurntSushi.ripgrep.MSVC'
            'sharkdp.fd'
            'sharkdp.bat'
            'eza-community.eza'
            'JesseDuffield.lazygit'
            'Neovim.Neovim'
            'Git.Git'
            'GitHub.cli'
            'equalsraf.win32yank'          # WSL の Neovim のクリップボード
            '7zip.7zip'
            'voidtools.Everything'
            'Microsoft.WSL'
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
            'Tailscale.Tailscale'
        )
        # ブラウザ・連絡・ユーティリティ・メディア（自宅）
        apps      = @(
            'Vivaldi.Vivaldi'
            'Ablaze.Floorp'
            'Microsoft.Edge'
            'Discord.Discord'
            'SlackTechnologies.Slack'
            'Microsoft.Teams'
            'Microsoft.Outlook'
            'Microsoft.365Copilot'
            'Google.JapaneseIME'
            'Mega.MEGASync'
            'Microsoft.OneDrive'
            'Malwarebytes.Malwarebytes'
            'Microsoft.WindowsApp'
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
        # 特定の機器が要るもの
        hardware  = @(
            'NZXT.CAM'
            'Yamaha.SteinbergUSBDriver'
        )
    }

    Profiles = @{
        Home = @('core', 'powertoys', 'dev', 'apps', 'drivers')
        Work = @('core', 'powertoys')
    }

    Optional = @('creative', 'games', 'hardware')

    Allow    = @{
        'Microsoft.PowerToys' = 'powertoys'
        'wez.wezterm.nightly' = 'wezterm'
        'Neovim.Neovim'       = 'nvim'
        'JesseDuffield.lazygit' = 'lazygit'
    }
}
