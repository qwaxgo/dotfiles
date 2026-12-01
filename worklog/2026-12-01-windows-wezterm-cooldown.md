# 2026-12-01 Windows のセットアップ、WezTerm、7 日待ち、Ubuntu・COSMIC

Windows（この PC: Windows 11、PowerShell 7、WezTerm nightly、PowerToys 0.102）で作業した。変更の一覧は CHANGELOG.md。
続きの人向けに、決めたことと分かったことを残す。

## 依頼と決めたこと（質問で確かめたもの）

- clone してスクリプト 1 回で Windows Terminal・PowerShell 7・winget のアプリまで。更新のスクリプトも（Windows と Linux）
- アプリ: VS Code とランタイム類は除く。クリエイティブ（VLC・nomacs 以外）・ゲーム・NZXT・Yamaha は任意（`-With`）。
  Wacom・Spacedesk・PhysX は入れる。Neovim・PowerToys・bat・eza・WezTerm を足す
- WezTerm: nightly、KevinSilvester/wezterm-config が土台、プラグインは sravioli 中心、キーは Leader（Ctrl+Space）+
  Ctrl/Alt（Win/Super は使わない）
- 職場: Windows Terminal + Ubuntu LTS（WSL）。PowerToys などはまとめて申請する予定なので、通らなかったときの代わりを
  用意する（Neovim は譲れない）。WezTerm も職場で使いたい
- 7 日待ち（自宅でも職場でも）。winget は自前で（初めて見てから 7 日）。初めてのセットアップは最新
- clone 先は `%USERPROFILE%\.dotfiles`。キーボードは US 配列、日本語入力の切り替えは Alt+`（fcitx5 も同じに）
- CapsLock: Keychron でも内蔵キーボードでも同じに → 単独で Esc / 押したままで Ctrl を kanata で（両 OS）。
  Keychron のファームウェアで同じにしても二重にならない（キーボードが先に変えて送る）
- USB の Fedora はまだ入れていない → 手順 B を COSMIC 用に書き直した

## 分かったこと

- smart-splits.nvim の v3 は WezTerm との連携が別リポジトリ（backend-wezterm、リリース無し）。v2 の `wezterm cli` は
  WSL の中から WEZTERM_PANE が届かず動かない → v2.1.1-final に固定し、`multiplexer_integration = false`、端に
  着いたら OSC 1337 のユーザー変数 DOTFILES_NAV で WezTerm に頼む（`.config/wezterm/glue/nav.lua`）。WSLENV で
  TERM_PROGRAM・WEZTERM_PANE を WSL に渡す
- Neovim 0.12 は端末に書くのに `nvim_ui_send` を使う（`io.stdout` は TUI と別のプロセス）
- `wezterm.plugin.require` は初めての URL なら最新を clone する → 先にロックの commit を同じフォルダ名で置く
  （`plugins/pins.lua`。名前は `/`→`sZs`、`:`→`sCs`、`.`→`sDs`）。`run_child_process` は require の中（読み込み中）
  では使えないので、wezterm.lua のいちばん外から呼ぶ
- `--config-file` で読ませても package.path は `~/.config/wezterm` → リンク（ジャンクション）が要る
- harbor の `sessions` フォルダは、強制終了のときに作れずに警告が出た（cmd の mkdir 経由。手で実行すると作れる）。
  setup.ps1 が先に作る
- PowerToys: Peek の Ctrl+Space はエクスプローラー・デスクトップでしか反応しない（ソースで確認）。Find My Mouse の
  `activation_method` は 0=左 Ctrl 2 回、1=右 Ctrl、2=振る、**3=ショートカット**（`FindMyMouse.h`）。
  Keyboard Manager に 0.102 から「単独で押したとき」（`condition: "alone"`、PR microsoft/PowerToys#49136、v0.102.3001 に入っている）
  → kanata が使えない職場の代わりにした（同じキーに「常に Ctrl」と付けたときの動きは未確認）
- antidote v2.3.0 は `preset:<repo> pin:<sha>` で clone 時に commit を固定する。`kind:defer` は romkatv/zsh-defer を
  勝手に取るので、それも固定した。`min-age` は commit の日付を見るので使わない
- npm の `min-release-age` は日数（npm 11.10、`definitions.js`）
- lazy.nvim の bump で lazy.nvim 自体は 2025-12-17 の commit になった（7 日以内に push があり、その前の push がそれ）
- WezTerm の `exists()` は `os.rename` をやめ `wezterm.read_dir` に

## この PC でしたこと（リポジトリの外）

- `~/.config/wezterm` → `~/.dotfiles/.config/wezterm`、`%LOCALAPPDATA%\nvim` → `~/.dotfiles/.config/nvim`（シンボリックリンク。
  setup.ps1 はジャンクションで作るが、同じ先を指していればそのまま）
- WezTerm nightly と Neovim を winget で入れた。WezTerm のプラグインと LazyVim のプラグインをロックの版で入れた
- PowerShell モジュール Microsoft.WinGet.Client 1.29.380 を入れた（`update.ps1 -DryRun` で）
- `windows/setup.ps1` を実行した（プロファイル home）。結果:
  - winget の Home のアプリは全部入った。前の `$PROFILE` は `~/.dotfiles-backup/20261201-133843` に退避して 1 行の読み込みに
  - Windows Terminal: 既定 PowerShell 7・Catppuccin（WT が `firstWindowPreference` を `persistedLayoutAndContent` に書き換えた）
  - スタートメニュー: PowerShell・archlinux・FedoraLinux-45 の WezTerm のショートカット。Find My Mouse = 3
  - kanata は `%LOCALAPPDATA%\dotfiles\kanata\kanata.exe` で動いていて、HKCU の Run に登録した
- 実行して分かったこと（直したものは CHANGELOG の（4））:
  - この PC では、winget の導入中（fd・bat・eza・lazygit）に、呼んだ側の PowerShell ごと終わることが何度もあった
    （ツールのシェルからも、Start-Process の子からも、WMI で起動したものからも）。1 つずつ `Start-Process winget -Wait
    -WindowStyle Hidden -RedirectStandardOutput` で呼ぶと終わらない → `Install-WingetPackages` をその形にした
  - `$PROFILE` の 1 行の行末に `# dotfiles` を付けていたため `}` がコメントになり、プロファイルが読まれていなかった
  - 実行ポリシーは Process スコープが優先されるので `Set-ExecutionPolicy -Scope CurrentUser` が例外を投げる（設定自体はされる）

## 職場版を分けた（同じ日の後半）

- Windows サンドボックスで setup（当時 `setup.ps1 -Work`）を通した結果:
  - winget の導入が終わらずに止まる → 20 分で打ち切り、0x8A150102（ほかのインストール中。MSI 1618）は 60 秒待って 3 回まで
  - WezTerm の winget（nightly）は manifest が同じ URL を指すためハッシュが合わない → GitHub の zip を直接（`lib/wezterm.ps1`）
  - PowerToys が 1618、Microsoft.365Copilot が止まった（365 系はその後、一覧から外した）
  - 2 回目のサンドボックスでは bootstrap が始まらなかった（bootstrap.log ができない）。原因は未調査
- 本人の決めたこと:
  - 職場は開発に最低限要る端末とエディタのセットだけ。業務に関係ないものは入れない（Discord・Slack も。Teams がある）。
    Zoom は申請や相手しだい。Microsoft 365 と Microsoft のアプリ（VS Code 以外）は会社の管理なので外す
  - Claude Code・Codex は選定と申請しだい。GitHub CLI は GitHub の SaaS 申請が通ったら。Docker Hub は使うとき SaaS 申請、
    コンテナは Rancher Desktop。シャドー IT・シャドー AI・BYOAI にしない
  - WinSCP と WinSSH-Pageant（NathanBeals）は自宅・職場の両方
  - インシデント防止のため、入口と一覧を自宅用と職場用で分ける（本体は共通）
  - Neovim は本体と LazyVim の両方の許可が要り、片方でも通らなければあきらめる。次の候補は Zed（AI を切る）
  - HackGen と Microsoft.WinGet.Client も許可制
  - リポジトリには職場の機密を書かない。許可の答えは新しくセットアップするたびにローカルで確かめるだけ
- 職場に入れるソフトの一覧（提供元・ライセンス・理由・SaaS かどうか）は、Git に入れず OneDrive に置いた

## 続き

- （済み）サンドボックスで `setup-work.ps1 -Allow nvim,lazyvim,wezterm` を通しで: 終了コード 0、23.5 分。1 回目は
  `run.ps1` が `-Allow` を `System.Object[]` にして渡していた（直した）。サンドボックスには OpenSSH クライアントが無く
  ssh ステップが警告を出す（サンドボックスだけのこと）
- Zed の設定のキー、WinSCP から鍵が見えるか、PowerToys の高度な貼り付けを止められるかを実機で

- docs/fedora-plan.md の「2026-12-01（3）で足したもの」の未検証を潰す（特に WezTerm の GUI でのペイン移動、Ubuntu、COSMIC）
- 7 日後に `update-home.ps1` で winget の更新が実際に走るか
