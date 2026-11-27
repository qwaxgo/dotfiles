# 2026-11-27 ODM Poser 開発コンテナ：リビルド後に設定が入らない問題

コンテナの外（WSL2 のホスト）で作業を続けるための引き継ぎメモ。要約のみ。

## 原因

- コンテナの git は 2.39。`~/.gitconfig` があると `git config --global` は `~/.config/git/config` を読まない。
- `setup_zsh.sh` が `user.name` を取れず「qwaxgo ではない」と判断し、最小構成で終了していた。
  そのためホストの zsh 設定と `~/.ssh/config` が入らなかった。

## やったこと（ODM-Poser リポジトリ。未コミット）

- `.devcontainer/setup_zsh.sh`
  - `git config --get user.name`（`--global` なし）に変更。
  - このリポジトリ（qwaxgo/dotfiles）を `~/.dotfiles` に clone / pull し、`.zshrc` と `.zsh_plugins.txt` を使う。
    失敗時はホストのマウントしたファイル、それも無ければ最小構成。
  - `~/.zshrc` は dotfiles のコピーから keychain と `/mnt/c/` の行を除き、`eza --icons` を `--icons=auto` にして作る。
  - GitHub の SSH ホスト鍵（api.github.com/meta）を `~/.ssh/known_hosts` に追加。
  - push だけ SSH にする（`url."git@github.com:".pushInsteadOf https://github.com/`）。
- `.devcontainer/devcontainer.json`: VS Code の Git はコンテナの `/usr/bin/git` を使う（`git.path`）。
  `dev.containers.copyGitConfig` はそのまま（有効）。
- README.md と CHANGELOG.md（日英）を更新。

## 認証の方針

- git の実体はコンテナの git。VS Code の Git 機能は有効のまま。
- GitHub への push は SSH。鍵はホストの ssh-agent が持ち、VS Code が転送する。
  コンテナ内ではパスフレーズを聞かれない。ホストで 1 回 `ssh-add` する。
  `~/.ssh/config` の `AddKeysToAgent yes` で、初回の入力後は agent に残る。

## コンテナの外で続けるとき

1. `/workspace` はホストのフォルダをそのままマウントしているので、ODM-Poser の変更はホスト側にもある。
2. このリポジトリを `~/.dotfiles` などに clone し、`.zshrc` と `.zsh_plugins.txt` を `~/` に置く。
3. ホストの `~/.zshrc` では `eza --icons` が `--icons=auto` になっていない。
   eza 0.21 以降は `ls <フォルダ>` が失敗するので、`--icons=auto` に直す。
4. ホストだけの設定（keychain、`BROWSER=/mnt/c/...`）は `~/.zshrc.local` に置く（コンテナには入らない）。

## 残っていること

- ODM-Poser の変更をコミットする（まだしていない）。
- 作り直し（Rebuild Container）で、新しい `setup_zsh.sh` が通ることを確認する。
- `.config/starship.toml` をコンテナの `~/.config/` に入れるか決める。
- 次回からこのフォルダに日付付きで足す。
