# CHANGELOG

dotfiles の変更の記録（Claude の作業もここに書く）。新しいものを上に。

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
