# 2026-11-29 引き継ぎ：dotfiles の作業を WSL の Arch（ホスト）で続ける

ここまでの作業は ODM-Poser の開発コンテナ（Debian）の中で行った。Fedora に移る前に、いったん WSL の
Arch のホストで、そこの Claude が dotfiles の作業を続けられるようにするためのメモ。

## まず読むもの

1. `CLAUDE.md`（作業のルール。変更は必ず `CHANGELOG.md`、最後にコミットと push のコマンドを示す）
2. `docs/fedora-plan.md`（決めたこと・制約・チェックリスト・未検証の項目）
3. `docs/usage.md`（使う人向けの手順。手順を変えたらここも直す）
4. `CHANGELOG.md`（何をいつ変えたか）

## 今の状態

- push 済み: `f9780e2`〜`93e4ce6`（zshrc の整理、LazyVim、Fedora のスクリプト、計画書）
- この引き継ぎと同じ回の変更（`CHANGELOG.md` の「2026-11-29（2）」）は、コンテナ内で作ってコミットと
  push のコマンドを渡した所まで。Arch で始める前に `git log origin/master` に入っているか確かめる。
  入っていなければ、コンテナはホームを永続化しないので、作り直す前にコンテナで push する
- **Fedora の上ではまだ一度も動かしていない**。済んでいるのは構文チェック、`install.sh link` の
  一時 HOME での確認、`ai` の切り替えの確認（claude だけ入った環境）

## Arch で始める

```bash
mkdir -p ~/src && git clone git@github.com:qwaxgo/dotfiles.git ~/src/dotfiles   # 既にあれば git pull
cd ~/src/dotfiles && claude    # または ai（Fedora に移ってから）
```

### Arch のホームには適用しない（明示的に頼まれない限り）

- `fedora/install.sh` は dnf 前提。Arch で動かしてよいのは `link windows keys wsl` だけ
  （`SKIP_OS_CHECK=1`。`pkg` は pacman に落ちる）。これはユーザーが決めた「移行前に Arch で
  wsl2-ssh-agent に切り替える」手順（`docs/usage.md` の 0、計画の A1b）。`link` は `~/.zshrc` などを
  置き換える（退避はされる）。切り替えた後は `~/.zshrc.local` に keychain の行を残さない
- Arch の今の `~/.zshrc` は古い内容のまま（`source ~/.keychain/$HOST-sh` がある版）

### Fedora の動作確認は Docker のコンテナで

Arch に Docker があれば、`docs/usage.md` の「7. Fedora のコンテナで試す」で `base locale zsh link lazyvim ai`
を確かめられる。WSL・systemd・Windows に関わるステップ（`windows` `migrate` `keys` `wsl` `native` `fonts` の一部、
`portable-usb.sh`）は、実機の Fedora でしか確かめられない。

## 気をつけること

- `.zshrc` は開発コンテナにもコピーされる（ODM-Poser の `setup_zsh.sh` が作り直すたびに `~/.dotfiles` を
  pull する）。push した `.zshrc` は次のリビルドからコンテナでも使われるので、壊すと全部のコンテナの zsh が壊れる。
  変更したら `zsh -n` と、計画書の「制約」に沿っているかを確かめる
- 環境変数 `AI_AGENT` は Claude Code 自身が使っている（`ai` の上書き用は `AI_CLI` にした）
- ODM-Poser の「パッチノートを日英で書く」ルールはこのリポジトリには関係ない。ここは `CHANGELOG.md`（日本語）

## 次にやること（候補）

1. 上の push を確かめる
2. Arch で `SKIP_OS_CHECK=1 ~/src/dotfiles/fedora/install.sh link windows keys wsl` を実際に動かし、
   止まった所を直す（Windows 側と wsl2-ssh-agent を実機で試せる最初の機会）
3. Docker の Fedora コンテナで `install.sh` を試し、`docs/fedora-plan.md` の「未検証・要確認」を潰す
   （パッケージ名、lazygit の COPR、HackGen の zip、Claude Code のインストーラ、npm の prefix）
4. 後回しの項目（weather の定期実行、starship の `custom.winget`、LazyVim の Extras）
5. Fedora の WSL ディストロを入れたら、手順 A（`docs/fedora-plan.md`）へ
