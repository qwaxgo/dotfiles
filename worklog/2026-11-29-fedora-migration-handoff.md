# 2026-11-29 Fedora 移行：スクリプト作成と WSL 側への引き継ぎ

ODM-Poser の開発コンテナ（Debian）の中で作った。ホストはまだ Arch（WSL）。要約のみ。

## やったこと

- 計画書 `docs/fedora-plan.md` と、スクリプト `fedora/install.sh`・`fedora/portable-usb.sh`、
  LazyVim の設定、`.zshrc` の整理（`CHANGELOG.md` 参照）。
- WSL のディストロはユーザーが自分で入れる。セットアップは Fedora 内のシェルスクリプトだけで、Windows 側
  （ssh-agent サービス、winget、鍵の取り込み）も `install.sh` から interop で行う（一度 PowerShell 版を
  作ったが、この方針で消した）。
- これまでの決定（会話で合意したもの）:
  - SSH は Windows の ssh-agent + wsl2-ssh-agent。keychain は移行後にやめる。
  - GitHub への push は SSH のまま（ODM-Poser の `pushInsteadOf`）。鍵はホストの agent から VS Code が転送。
  - ODM-Poser の開発コンテナは `CLAUDE_CONFIG_DIR=/home/node/.claude` と zsh 履歴のボリュームで永続化済み。

## 確かめたこと / まだのこと

- 済: `bash -n`、`zsh -n`、開発コンテナの加工（`keychain`・`/mnt/c/` の行を消す）を通した `.zshrc` の
  `zsh -n`、一時的な HOME での `fedora/install.sh link`。
- まだ: Fedora の上での実行は一度もしていない。interop を使う `windows`・`migrate` も未実行。
  計画書の「未検証・要確認」を上から潰す。

## WSL 側（Fedora に移った後のスレッド）で続けること

1. `docs/fedora-plan.md` の手順 A を進め、引っかかった所はスクリプトを直して `CHANGELOG.md` に書く。
2. 手順 A5・A6 の確認結果（`ssh-add -l`、コンテナからの push）をこのフォルダに日付付きで残す。
3. Arch を消したら、keychain まわり（`.zshrc.local`、`ssh-agent.zsh` の分岐、`pacman_check_updates.sh`）を消す。
4. ネイティブ（手順 B）は USB SSD が届いてから。
