# 2026-12-29 ノート PC（AMD）のセットアップ

## やったこと

- Windows: `bootstrap-home.ps1`、続けて `-With creative,games,hardware`（NZXT CAM と PhysX は機器が無いので対象外）
- WSL: Windows の機能が無効で、WSL 本体も壊れていた（`REGDB_E_CLASSNOTREG`）。機能を有効にして再起動し、
  `winget upgrade Microsoft.WSL`（管理者）で直った
- FedoraLinux-45 を入れて `linux/install-home.sh`。コマンド・リンク・Docker・wsl2-ssh-agent を確かめた

## 残り

- 初回の導入で `lazy-lock.json` が新しい版に書き換わる（Windows と Fedora の両方。今回はロックを戻して restore し直した）。
  `Lazy! restore` の前に、無いプラグインが最新で入るのが原因と考えられる（未確認）。7 日待ちのために直す
- Windows の Neovim: C コンパイラと `tree-sitter` が無く、構文解析の部品が入らない
- SSH の鍵（エージェントは空）、Tailscale・Claude Code・Codex のサインイン
- VS Code の併導入と、職場で Neovim / LazyVim の許可が出ないときの代わり（Neovim 本体だけ許可の場合も）

## 予備のエディタ（VS Code・Zed）と職場の段階分け

承認された案を実装し、このノート PC に `setup-home.ps1 -Only packages,vscode,zed` で入れた（開発中の `~\dotfiles` から）。
VS Code 1.151.1・拡張 9 個（ピンの版）・Zed。

- 最初は拡張が全部失敗した: Avast の Web シールドが HTTPS を検査していて、Node が `unable to verify the first certificate`。
  `--use-system-ca` を付けて直した
- VS Code の中のキーは、一時プロフィールで起動して `vscode-neovim.send` でキーを送って確かめた（移動・H/L・Space -・Space |・Space wd・Space bd）。
  `XDG_CONFIG_HOME` を `~\dotfiles\.config` にして開発中の設定を読ませた
- **普段の VS Code にはまだ効かない**: `%LOCALAPPDATA%\nvim` は `~\.dotfiles`（master）を指す。コミットして master に入れ、pull するまで、
  VS Code の中の Neovim は今の LazyVim の設定を読む

確かめたこと: PowerShell の構文（setup の入口は 5.1 も）、`bash -n` と `zsh -n`、職場の許可の組み合わせごとのアプリと拡張の一覧、
一時フォルダでの VS Code の設定の書き込み、Fedora の WSL でのキー生成（2 回目は差分なし）とプラグインなしの起動。

まだ確かめていないこと:
- VSCodeVim（自宅では入れない）、Which Key の画面、`keybindings.json` の Ctrl・Alt のキー、Zed のキー
- 職場の段階の実機（許可の組み合わせはファイルを差し替えて確かめただけ）
- ネイティブの Fedora には VS Code・Zed を入れる処理が無い（WSL は Windows の VS Code からつなぐ）

残り（前から）: 初回の導入で `lazy-lock.json` が書き換わる（7 日待ちを通らない版が入る）ことの修正。

## lazy-lock.json が初回の導入で書き換わる不具合

原因: lazy.nvim は足りないプラグインを何回かに分けて入れ、1 回ごとに `manage/lock.lua` の `update` がロックを
「入っているもの」だけで書き直す。2 回目に入るもの（LazyVim が持つプラグイン）は版の指定が無くなって最新になる。
直し方: `config/lazy.lua` で起動時のロックを覚え、`Lock.get` に無ければそれを返す（lazy.nvim の内部の関数を
差し替えているので、lazy.nvim を上げたら確かめる）。

確かめ方: Fedora の WSL で空の `XDG_DATA_HOME` と設定の写しを使って `nvim --headless "+Lazy! restore" +qa`。
直す前はロックと違う版が 15 個、直した後は 0 個。Windows では確かめていない。