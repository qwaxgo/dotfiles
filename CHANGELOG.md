# CHANGELOG

dotfiles の変更の記録（Claude の作業もここに書く）。新しいものを上に。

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
