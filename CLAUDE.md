# dotfiles（qwaxgo）

Arch / Fedora（WSL とネイティブ）と開発コンテナで使う設定と、Fedora のセットアップスクリプト。
今の計画と進み具合: `docs/fedora-plan.md`。使う人向けの手順: `docs/usage.md`（手順を変えたらここも直す）。直近の引き継ぎ: `worklog/` の最新ファイル。

## 作業のルール

- **変更したら必ず `CHANGELOG.md` に書く**（先頭の今日の日付の見出しに 1 行ずつ。無ければ見出しを足す）。
  Claude の更新記録はここで管理する。まとまった作業・調査・引き継ぎは `worklog/YYYY-MM-DD-<題>.md` にも残す。
- 計画が進んだら `docs/fedora-plan.md` のチェックボックスと「未検証・要確認」を更新する。
- コミットも push もしない。最後に、作業ごとに分けた `git add <パス>` / `git commit` のコマンドと、
  続けて `git push` のコマンドを示す（`feat:` `fix:` `docs:` `chore:` + 日本語の要約、コロンの後に空白なし）。
- `.zshrc` は開発コンテナにもコピーされる。ホスト専用の設定は `.config/zsh/*.zsh` か `~/.zshrc.local` へ。
  ツールは `command -v` で確かめてから使う。詳しくは計画の「制約」。
- スクリプトは何度実行しても同じ結果になるように書く。**ディスクの分割・フォーマット・マウントの設定は
  スクリプトでしない**（ウィザードで手動。スクリプトは結果を確かめるだけ）。
- WSL のディストロ自体はユーザーが入れる。セットアップは Linux 内のシェルスクリプト（`linux/install.sh`。`fedora/install.sh` はそれを呼ぶだけ）と Windows の
  `windows/setup.ps1`（Windows 側のアプリ・フォント・端末）で行う。WSL から Windows の ssh-agent や鍵を扱う所だけ interop（`powershell.exe`）。
- プラグインやツールの版は 7 日待ちのロック・ピンで決める（`docs/cooldown.md`）。最新を取りに行く処理を足さない。
- 変更したら `bash -n fedora/*.sh linux/*.sh` と `zsh -n .zshrc .zshenv .config/zsh/*.zsh` を通す。`windows/*.ps1` は PowerShell の構文チェック（`setup.ps1` は Windows PowerShell 5.1 でも読めること。日本語を含む .ps1 は BOM 付き UTF-8）。
