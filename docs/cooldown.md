# 更新を 7 日遅らせる（サプライチェーン対策）

乗っ取られたリポジトリやパッケージに悪いものが入っても、たいてい数日のうちに見つかって消される。
そこで、プラグインやツールは**公開から 7 日経った版だけ**を使う。自宅でも職場でも同じ。

## 何をどう遅らせるか

| もの | 版の決め方 | 書いてある所 |
|---|---|---|
| WezTerm のプラグイン（sravioli の harbor など） | push から 7 日経った commit | `.config/wezterm/plugins-lock.json` |
| Neovim のプラグイン（LazyVim） | push から 7 日経った commit（smart-splits は v2 の最終版に固定） | `.config/nvim/lazy-lock.json` |
| VS Code の拡張 | マーケットプレイスで公開から 7 日経った正式版。自動更新は切る | `pins/vscode-extensions.json` |
| Mason（LSP など） | 7 日経ったレジストリのリリース | `pins/releases.json` の `mason-registry` |
| zsh のプラグイン（antidote） | push から 7 日経った commit | `.zsh_plugins.txt` の `preset:… pin:…` |
| GitHub のリリース（Neovim・starship・lazygit・kanata・HackGen・wsl2-ssh-agent・antidote） | 公開から 7 日経った正式リリース。sha256 も | `pins/releases.json` |
| winget のアプリ | 新しい版を**この PC が初めて見てから** 7 日（winget に公開日が無いため） | `%LOCALAPPDATA%\dotfiles\winget-seen.json` |
| PowerShell のモジュール（Microsoft.WinGet.Client） | PSGallery の公開日から 7 日 | （その場で選ぶ） |
| npm（codex・devcontainer CLI） | 公開から 7 日（`--before`、npm 11.10 からは `~/.npmrc` の `min-release-age=7`） | `~/.npmrc` |
| WezTerm 本体（Fedora の COPR） | RPM のビルドから 7 日 | （その場で選ぶ） |
| WezTerm 本体（Windows。GitHub の nightly の zip） | nightly は古いビルドが残らないので、**初めて見たビルドを落として取っておき** 7 日後に入れる。sha256 は GitHub の値で確かめる。初めてのセットアップは最新 | `%LOCALAPPDATA%\dotfiles\weztermuilds.json` |
| ディストロのパッケージ（dnf・apt） | 待たない（署名された公式のリポジトリ） | |

日時は GitHub の記録（リポジトリの push の時刻、リリースの公開時刻）を使う。commit の日付は書き換えられるので
使わない。タグが公開の後に付け替えられていないか、固定する commit がブランチの先にあるか（force push で
消されていないか）も確かめる。

## 流れ

1. **自宅で** `update-home.ps1 -Bump` か `linux/update-home.sh --bump`（職場の入口には無い）（中身は `nvim -l scripts/cooldown.lua bump all`）。
   ロックとピンを 7 日前の版に書き換える。`git diff` で見て、コミットして push
2. **どこでも** `update-home.ps1` / `update-work.ps1`、`linux/update-home.sh` / `update-work.sh`: pull して、ロックとピンの版に合わせる（新しいものは取りに行かない）

`scripts/cooldown.lua` の使い方:

```sh
nvim -l scripts/cooldown.lua bump [wezterm|lazy|zsh|releases|vscode|all]   # ロックを新しくする（GitHub API）
nvim -l scripts/cooldown.lua apply-wezterm                           # WezTerm のプラグインをロックの版に
nvim -l scripts/cooldown.lua status                                  # 今のロックの様子
```

`lazy-lock.json` を新しくしたら、素の Neovim・VS Code 用のキーも作り直す（`scripts/genkeys.sh`。`update-home.sh --bump` は自動。
Windows で `-Bump` したときは、Linux で実行する）。

GitHub API は `gh auth token` か環境変数 `GITHUB_TOKEN` を使う（無いと 1 時間 60 回までで、lazy の bump は足りない）。

## してはいけないこと

- Neovim の `:Lazy update` / `:Lazy sync`（最新を取ってくる。`lazy-lock.json` も書き換わる）。戻すときは
  `git checkout .config/nvim/lazy-lock.json` してから `:Lazy restore`
- `wezterm.plugin.update_all()`（最新を取ってくる。この設定では呼んでいない）
- `antidote update`（`antidote` 自体も最新になる）
- `winget upgrade --all`

## 遅らせていないもの

- Claude Code（公式インストーラ・自分で更新する）。遅らせるなら `~/.claude/settings.json` に
  `"autoUpdatesChannel": "stable"`（安定版の流れ。7 日ではない）
- Mason が入れるツールそのもの（レジストリは固定しているので、版はレジストリが決めたもの）
- treesitter のパーサー（nvim-treesitter の版に従う）
