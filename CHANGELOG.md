# CHANGELOG

dotfiles の変更の記録（Claude の作業もここに書く）。新しいものを上に。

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
