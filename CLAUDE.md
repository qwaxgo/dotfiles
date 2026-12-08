# dotfiles（qwaxgo）

Arch / Fedora（WSL とネイティブ）と開発コンテナで使う設定と、Fedora のセットアップスクリプト。
今の計画と進み具合: `docs/fedora-plan.md`（キーのチートシートは `docs/cheatsheet-plan.md`）。使う人向けの手順: `docs/usage.md`（手順を変えたらここも直す）。直近の引き継ぎ: `worklog/` の最新ファイル。

## 作業のルール

- **変更したら必ず `CHANGELOG.md` に書く**（先頭の今日の日付の見出しに 1 行ずつ。無ければ見出しを足す）。
  Claude の更新記録はここで管理する。まとまった作業・調査・引き継ぎは `worklog/YYYY-MM-DD-<題>.md` にも残す。
- 計画が進んだら `docs/fedora-plan.md` のチェックボックスと「未検証・要確認」を更新する。
- コミットも push もしない（頼まれたときだけ）。最後に、作業ごとに分けたコミットの予定を `.git/commit-plan.json` に書き
  （`head` は今の HEAD、`trailer` は Co-Authored-By の行、`commits` に `message` と `paths`。形は `scripts/commit-plan.ps1`）、
  ワンボタンで全部コミットするコマンド `pwsh -File scripts\commit-plan.ps1` と、push もするなら `-Push` 付きを示す。
  メッセージは `feat:` `fix:` `docs:` `chore:` + 日本語の要約、コロンの後に空白なし。予定は今の作業の変更だけにし、
  前のセッションの未コミットの変更が残っていたら中身を見てメッセージを付け直す。
- `.zshrc` は開発コンテナにもコピーされる。ホスト専用の設定は `.config/zsh/*.zsh` か `~/.zshrc.local` へ。
  ツールは `command -v` で確かめてから使う。詳しくは計画の「制約」。
- スクリプトは何度実行しても同じ結果になるように書く。**ディスクの分割・フォーマット・マウントの設定は
  スクリプトでしない**（ウィザードで手動。スクリプトは結果を確かめるだけ）。
- WSL のディストロ自体はユーザーが入れる。セットアップは Linux 内のシェルスクリプト（入口 `linux/install-home.sh` / `install-work.sh`、本体 `linux/core/`。
  `fedora/install.sh` は install-home.sh を呼ぶだけ）と Windows の `windows/setup-home.ps1` / `setup-work.ps1`（本体
  `windows/lib/setup-core.ps1`。Windows 側のアプリ・フォント・端末）で行う。WSL から Windows の ssh-agent や鍵を扱う所だけ interop（`powershell.exe`）。
- **入口（実行するファイル）は自宅用と職場用で分ける**（取り違えの事故を防ぐ）。一覧も別のファイル
  （`windows/packages-home.psd1` / `packages-work.psd1`、`linux/packages-home.sh` / `packages-work.sh`）。職場の入口は
  自宅の一覧を読まない。本体は入口と `profile.json` が食い違ったら止まる。
- 職場版は開発に最低限要る端末とエディタのセットだけを入れ、ほかは許可（`allow.json`）があるときだけ。セキュリティと
  開発の業務に関係ないものは入れない。シャドー IT・シャドー AI・BYOAI にしない（許可の無いものは入れず、入れたものの
  AI・自動更新・送信は切る）。職場に入るものを足すときは、迷えば本人に確かめる（`docs/work-fallbacks.md`）。
- このリポジトリは自分の設定。**職場の機密（会社名・社内の URL やホスト名・申請の中身）は書かない**。許可の答えは
  各 PC の `~/.config/dotfiles/profile.json` だけ（リポジトリに入れない）。
- プラグインやツールの版は 7 日待ちのロック・ピンで決める（`docs/cooldown.md`）。最新を取りに行く処理を足さない。
- 変更したら `bash -n fedora/*.sh linux/*.sh linux/core/*.sh` と `zsh -n .zshrc .zshenv .config/zsh/*.zsh` を通す。`windows/*.ps1` は PowerShell の構文チェック（入口の `setup-*.ps1` と `lib/setup-core.ps1` は Windows PowerShell 5.1 でも読めること。日本語を含む .ps1 は BOM 付き UTF-8）。
