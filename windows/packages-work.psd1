@{
    # 職場の winget のアプリ（windows/setup-work.ps1 が入れ、windows/update-work.ps1 が 7 日待ってから更新する）。
    # 自宅の一覧（packages-home.psd1）とは別のファイル: 職場の入口はこのファイルしか読まない（取り違えの事故を防ぐ）。
    #
    # 方針: 開発に最低限要る端末とエディタのセットだけ。ほかは申請して許可（allow）が出たものだけ。
    #       セキュリティと開発の業務に関係ないものは一切入れない（連絡は会社の Teams。Discord・Slack は入れない）。
    #       Microsoft 365 と Microsoft のアプリ（Edge・Teams・Outlook・OneDrive など）は会社が管理しているので扱わない
    #       （VS Code だけは、許可を確かめて入れる）。
    #       シャドー IT・シャドー AI・BYOAI にしない: 許可の無いものは入れず、入れたものの AI・自動更新・送信は切る。
    #       足すときは、迷えば本人に確かめる（docs/work-fallbacks.md）
    #
    # Groups:  グループ名 → winget の ID
    # Default: 入れるグループ
    # Allow:   許可が要る ID → 許可の名前（~/.config/dotfiles/profile.json の allow。項目と説明は allow.json）。
    #          配列は全部が要る、'a|b' はどれか 1 つでよい
    # WezTerm（許可 wezterm）は winget ではなく lib/wezterm.ps1 が GitHub の公式リリースの zip で入れる
    Groups  = @{
        # 端末・シェル・エディタの最低限
        core      = @(
            'Microsoft.PowerShell'
            'Microsoft.WindowsTerminal'
            'Microsoft.WSL'
            'Git.Git'
            'Starship.Starship'
            'ajeetdsouza.zoxide'
            'junegunn.fzf'
            'eza-community.eza'            # 許可 font か nerdfont（アイコンが Nerd Font 前提。無ければ ls・ll は標準のまま）
            'sharkdp.bat'
            'BurntSushi.ripgrep.MSVC'
            'sharkdp.fd'
            'Neovim.Neovim'                # 許可 nvim（lazyvim が無ければプラグインなしの設定）
            'BrechtSanders.WinLibs.POSIX.UCRT'   # 許可 nvim と lazyvim（C コンパイラ。構文解析の部品を作る）
            'equalsraf.win32yank'          # 許可 nvim（WSL の Neovim のクリップボード）
            'JesseDuffield.lazygit'        # 許可 lazygit
        )
        # ファイル転送と SSH の鍵。WinSSH-Pageant は Windows の ssh-agent を Pageant として見せ、
        # WinSCP がその鍵を使えるようにする（lib/ssh.ps1 がサインイン時の起動を確かめる）
        ssh       = @(
            'WinSCP.WinSCP'
            'NathanBeals.WinSSH-Pageant'
        )
        # 申請して許可が出たら（業務で使う道具。自宅にも同じものを入れている）
        tools     = @(
            'TeraTermProject.teraterm'     # 許可 teraterm（端末。シリアル・SSH・Telnet）
            'sakura-editor.sakura'         # 許可 sakura（サクラエディタ）
            'DuckDB.cli'                   # 許可 duckdb（CSV・Parquet を SQL で）
            'zarunbal.LogExpert'           # 許可 logexpert（ログの閲覧）
        )
        powertoys = @(
            'Microsoft.PowerToys'          # 許可 powertoys
        )
        # 申請して許可が出たら
        work      = @(
            'GitHub.cli'                   # 許可 github（GitHub の SaaS 申請）
            'SUSE.RancherDesktop'          # 許可 rancher（コンテナ。Docker Desktop は有償なので使わない）
            'Zoom.Zoom'                    # 許可 zoom（申請や相手しだい。社内は Teams）
            'ZedIndustries.Zed'            # 許可 zed で、nvim の許可が無いときだけ（AI と自動更新は切る: lib/zed.ps1）
            'Microsoft.VisualStudioCode'   # 許可 vscode（予備のエディタ。設定と拡張は lib/vscode.ps1）
        )
    }

    # この許可があるときは入れない（Neovim が使えるなら Zed は要らない）
    Unless  = @{
        'ZedIndustries.Zed' = 'nvim'
    }

    Default = @('core', 'ssh', 'tools', 'powertoys', 'work')

    Allow   = @{
        'Neovim.Neovim'         = 'nvim'
        'BrechtSanders.WinLibs.POSIX.UCRT' = @('nvim', 'lazyvim')
        'equalsraf.win32yank'   = 'nvim'
        'JesseDuffield.lazygit' = 'lazygit'
        'eza-community.eza'     = 'font|nerdfont'
        'Microsoft.PowerToys'   = 'powertoys'
        'GitHub.cli'            = 'github'
        'SUSE.RancherDesktop'   = 'rancher'
        'Zoom.Zoom'             = 'zoom'
        'ZedIndustries.Zed'     = 'zed'
        'Microsoft.VisualStudioCode' = 'vscode'
        'TeraTermProject.teraterm' = 'teraterm'
        'sakura-editor.sakura'  = 'sakura'
        'DuckDB.cli'            = 'duckdb'
        'zarunbal.LogExpert'    = 'logexpert'
    }
}
