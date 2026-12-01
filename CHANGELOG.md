# CHANGELOG

dotfiles の変更の記録（Claude の作業もここに書く）。新しいものを上に。

## 2026-12-01（4）

- `windows/setup.ps1` をこの PC で実行して見つけた問題を直した:
  - `$PROFILE` に書く 1 行の行末コメントが閉じ括弧 `}` まで消し、プロファイルが読まれなかった。コメントを外し、
    前に setup.ps1 が書いた古い中身は退避せずに書き直すようにした
  - 実行ポリシー: Process スコープが優先されて `Set-ExecutionPolicy` が例外になる → 結果（CurrentUser が RemoteSigned か）で判断
  - kanata の `--check` の結果を、GUI 版でも終了コードが取れるように `Start-Process -Wait` で見る
  - 入れたばかりの nvim などが見つかるように、始めに PATH を読み直す（`update.ps1` も）
- `windows/lib/winget.ps1`: `winget install` を別のプロセスで動かして待つ（直接呼ぶと、出力をパイプしているときに
  呼んだ側の PowerShell ごと終わることがあった）。ログは一時フォルダに置き、最後の数行だけ出す
- `windows/profile.ps1`: PSReadLine の予測の表示は、出力をリダイレクトしていないときだけ有効にする（`pwsh -Command` で例外になった）

## 2026-12-01（3）

- `windows/` を追加: `setup.ps1`（Windows PowerShell 5.1 から始めて PowerShell 7 で続ける。winget のアプリ・HackGen・
  リンク・`$PROFILE`・Windows Terminal・スタートメニュー・PowerToys・CapsLock・WezTerm・LazyVim）と `update.ps1`
- `windows/packages.psd1`: winget のアプリ（VS Code とランタイム類は除く。クリエイティブ・ゲーム・NZXT・Yamaha は `-With`）
- `windows/profile.ps1`: 今の PowerShell のプロファイルを移した（JetBrainsMono をやめ HackGen、starship は dotfiles の設定、
  依存の自動導入は setup.ps1 へ、端末との連携 OSC 7 / OSC 9;9 / OSC 133 / DOTFILES_CMD を追加）
- `windows/terminal/dotfiles.json`: Windows Terminal に足す設定（既定 PowerShell 7、Catppuccin Mocha、WezTerm とそろえたキー、
  前のタブを戻す、Rancher などのプロファイルを隠す、WSL は Linux のホームで開く）
- 職場用: `~/.config/dotfiles/profile.json`（`-Work -Allow ...`）で PowerToys・kanata・WezTerm などを許可されたものだけに。
  通らなかったときの代わりを `docs/work-fallbacks.md` と `windows/vscode/keybindings.json` に
- `.config/wezterm/` を追加: KevinSilvester/wezterm-config を土台に、sravioli の harbor・chord・mosaic・lantern、
  Neovim とのペイン移動（`glue/nav.lua`）、WSL・SSH のドメイン、起動メニュー、PowerToys Awake、Windows のシステム情報、
  通知、エクスプローラーで開く。Leader は Ctrl+Space
- `.config/nvim`: smart-splits.nvim（v2.1.1-final に固定。端に着いたらユーザー変数で WezTerm に頼む）、IS_NVIM を立てる
  `config/wezterm.lua`、lazy の更新の確認を止め lazy.nvim 自体も `lazy-lock.json` の版で、Mason のレジストリを固定
- `.config/nvim/lazy-lock.json` をコミット（push から 7 日経った commit）
- `.zsh_plugins.txt`: プラグインを `preset:… pin:…` で 7 日前の commit に固定（`kind:defer` が使う zsh-defer も）
- `.config/zsh/wezterm.zsh` を追加: OSC 7・OSC 133（WezTerm と Windows Terminal）、終わったコマンドを WezTerm に知らせる
- 7 日待ち（サプライチェーン対策）: `scripts/cooldown.lua`（ロックとピンを GitHub の push・公開の時刻で 7 日前の版に）、
  `pins/releases.json`（GitHub のリリースの版と sha256）、`.config/wezterm/plugins-lock.json`、winget は初めて見てから 7 日、
  npm は `--before` と `min-release-age`。説明は `docs/cooldown.md`
- `linux/install.sh`・`linux/update.sh`・`linux/lib.sh` を追加: `fedora/install.sh` を移して Ubuntu（apt）にも対応。
  Neovim（Ubuntu）・starship・lazygit・wsl2-ssh-agent・HackGen・antidote はピンの版を sha256 を確かめて入れる。
  `Lazy! sync` をやめ `Lazy! restore`。lazygit の COPR と starship のインストーラをやめた
- `linux/install.sh` に `wezterm`（COPR の nightly をビルドから 7 日）・`kanata`・`cosmic`（Super+T を WezTerm）を追加。
  `native` は COSMIC でも fcitx5 にし、切り替えを Alt+` に
- `fedora/install.sh` は `linux/install.sh` を呼ぶだけに
- `.config/kanata/kanata.kbd` を追加: CapsLock を単独で Esc / 押したままで Ctrl（Windows と Linux で同じ）
- `.config/starship.toml`: `custom.weather` は Linux だけ、`custom.winget` は Windows だけで pwsh に
- `.gitattributes` を追加（改行は LF、`.cmd` `.bat` は CRLF）
- `CLAUDE.md`: セットアップの場所（`linux/`・`windows/`）、7 日待ちの決まり、構文チェックに `linux/*.sh` と `windows/*.ps1` を足した
- `docs/keybindings.md`・`docs/windows.md`・`docs/work-fallbacks.md`・`docs/cooldown.md` を追加、README・`docs/usage.md`
  （Ubuntu の 1b、COSMIC）・計画（手順 B を COSMIC に、決めたこと、未検証）を更新

## 2026-12-01（2）

- 前の変更の誤りを直した: 「VS Code 同梱の ripgrep を使う」は逆だった。Todo Tree などの拡張機能は VS Code 同梱の
  rg（`vscode-ripgrep`）を見つけられないので、VS Code の外で入れた rg を指す必要がある
- `fedora/install.sh` `devc`: WSL の VS Code サーバーのマシン設定に `todo-tree.ripgrep.ripgrep: /usr/bin/rg` を入れる
  （Windows のユーザー設定の `rg.exe` より優先）
- ワークスペースの ODM-Poser・astraxgo: `devcontainer.json` の `/usr/bin/rg` の指定を戻し、理由をコメントに書いた
- `docs/usage.md`・計画の ripgrep の説明を直した

## 2026-12-01

- WSL で鍵が見えない（`ssh-add -l` が `communication with agent failed`）のを修正: Windows PowerShell 5.1 は
  `-Command -` で標準入力から読む 26 文字以上の行を壊し、wsl2-ssh-agent の PowerShell 側が構文エラーで動いて
  いなかった。`.local/bin/wsl2-ssh-agent-pwsh`（PowerShell 7 を `-NoProfile` で）を `--powershell-path` に渡す
- `fedora/install.sh` `wsl`: unit を取ってきて書き換えるのをやめ、自分で書く。ソケットは
  `$XDG_RUNTIME_DIR/wsl2-ssh-agent/agent.sock`（`.zshenv` も）。`Restart=always`（諦めると終了コード 0 で
  終わり、`on-failure` では戻らなかった）。鍵が無いのか繋がらないのかを分けて表示
- `fedora/install.sh` `windows`: PowerShell 7 を winget で入れる
- `fedora/install.sh` `docker`: WSL で `~/.docker/config.json` が無ければ置く（Windows の Rancher Desktop の
  `docker-credential-secretservice` を docker が自動で使い、イメージの取得が失敗していた）
- `.local/bin/devc` とステップ `devc` を追加: 公式の devcontainer CLI で開発コンテナを作り、中で LazyVim を開く。
  VS Code と同じ `devcontainer.json`・同じコンテナを使う。ホストの ssh-agent のフォルダをマウントする
- `.config/nvim`: コンテナの中ではクリップボードを OSC 52 に
- `.config/zsh/ssh-agent.zsh`: rc から起動するときも PowerShell 7 で
- ワークスペースの ODM-Poser・astraxgo（別リポジトリ）: `devcontainer.json` の `/usr/bin/rg` の指定を外し、
  VS Code 同梱の ripgrep を使うように
- `docs/usage.md` に「5. 開発コンテナを LazyVim で使う（devc）」と困ったときの項目、計画と README を更新

## 2026-11-29（3）

- `fedora/install.sh`: 鍵を Windows の ssh-agent に入れる所を `migrate` から新しいステップ `keys` に分けた。
  読む場所は `MIGRATE_FROM` のディストロ、無ければこのディストロの `~/.ssh`。登録済みの鍵は飛ばす
- `fedora/install.sh`: パッケージを入れる `pkg` が dnf の無い環境では pacman を使うようにした。
  移行前の Arch でも `SKIP_OS_CHECK=1 install.sh link windows keys wsl` で wsl2-ssh-agent に切り替えられる
- `docs/usage.md` に「0. （移行前）Arch で wsl2-ssh-agent に切り替える」、計画に A1b、引き継ぎ資料を更新

## 2026-11-29（2）

- `fedora/install.sh` にステップ `ai` を追加: Claude Code（公式インストーラ）と Codex（npm、置き場所は `~/.local`）
- 切り替えコマンド `.local/bin/ai` を追加（`ai use claude|codex`、`ai status`、`ai update`、`AI_CLI=` で一時上書き）
- 端末フォントを HackGen Console NF に変更（ネイティブは `/usr/local/share/fonts`、WSL は Windows にユーザー単位で登録）。
  JetBrainsMono Nerd Font はやめた
- `migrate` で `~/.codex` と `~/.config/ai` も移すようにした
- Docker の Fedora コンテナの中を WSL と誤判定しないようにした（`/.dockerenv` を見る）
- セットアップ手順 `docs/usage.md` と、Arch 側への引き継ぎ `worklog/2026-11-29-handoff-to-arch.md` を追加
- `CLAUDE.md`: 最後に push のコマンドも示すルールにした

## 2026-11-29

- Fedora のセットアップスクリプトを追加: `fedora/install.sh`（WSL とネイティブ。ディストロは入れてある前提。
  日本語化、zsh、LazyVim、Docker、wsl2-ssh-agent、RPM Fusion、Mozc と SKK、デュアルブートの時計。
  WSL では interop で Windows 側の ssh-agent サービス・Nerd Font・win32yank も入れ、`MIGRATE_FROM=` で
  旧ディストロの設定と SSH 鍵（Windows の ssh-agent へ）を移す）
- USB SSD 用のポータブル化スクリプトを追加: `fedora/portable-usb.sh`（ディスク操作はせず、結果を確かめる）
- LazyVim の設定を追加: `.config/nvim`（Catppuccin Mocha）
- `.zshrc`: ホスト専用の設定（keychain、`BROWSER`）を `.config/zsh/ssh-agent.zsh` と `.config/zsh/wsl.zsh` へ
  分け、ツールはあるときだけ使うようにした。EDITOR は nvim があれば nvim。`eza --icons=auto`。
  `~/.zshrc.local` があれば読む
- `.zshenv` を追加: WSL で wsl2-ssh-agent のソケットを `SSH_AUTH_SOCK` にする
- `.local/bin/dnf_check_updates.sh` を追加
- 計画書 `docs/fedora-plan.md`、`CLAUDE.md`、`README.md`、この `CHANGELOG.md` を追加
