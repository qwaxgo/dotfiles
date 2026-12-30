# 2026-12-30 ノート PC の残り作業

## やったこと

- Windows の Neovim: C コンパイラ（WinLibs）が無くて構文解析の部品が作れなかった。自宅の一覧と、職場の一覧
  （`nvim` と `lazyvim` の許可があるときだけ）に追加
- WSL の Fedora の確認（結果は `docs/fedora-plan.md`）
- VS Code: `keybindings.json` と生成したキーが呼ぶコマンド 81 個がすべて存在する（一時プロフィールで `getCommands`）
- Zed: `keymap.json` の操作名 119 個がすべて存在する（`zed --dump-all-actions` の一覧と照合）。起動のエラーは
  ログに出ないので、ログでは確かめられない

## まだ確かめていないこと

- VS Code と Zed で実際にキーを押したときの動き（Ctrl・Alt のキー）。エディタへのキー入力は自動化できないので手で
- 職場の段階の実機

## ご本人の操作が要るもの

- SSH の鍵の登録、Tailscale・Claude Code・Codex のサインイン
- USB SSD のネイティブの Fedora（`docs/fedora-plan.md` の手順 B）
