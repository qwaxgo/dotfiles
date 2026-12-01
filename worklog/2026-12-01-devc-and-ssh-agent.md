# 2026-12-01 開発コンテナを LazyVim で（devc）、WSL で鍵が見えない問題

Fedora 45（WSL）へ移った後の作業。変更の一覧は CHANGELOG.md。

## 鍵が見えない問題（install.sh の「鍵が見えない」）

- 症状: `ssh-add -l` が `communication with agent failed`。サービスは 5 分ほどで終了コード 0 で止まっていた。
- 原因: wsl2-ssh-agent は `powershell.exe -Command -` の標準入力に PowerShell のスクリプトを流す。
  このPCの Windows PowerShell 5.1.26100.9818 は、標準入力から読む行が 26 文字以上だと壊す
  （`"aaaa…"` で 25 文字は通り、26 文字で何も出ない）。そのため関数の定義が構文エラーになり、`Log`・`ReadMessage`
  が無いと言われていた。プロファイルは無く、スクリーンリーダーの設定（wsl2-ssh-agent の issue #16）も関係なかった。
  WSL の interop 自体は正常（`[Console]::In.ReadToEnd()` で 4000 文字読めた）。PowerShell 7.7（pwsh.exe）は正常。
- 対処: `.local/bin/wsl2-ssh-agent-pwsh` を `--powershell-path` に渡す（pwsh.exe を `-NoProfile -NonInteractive` で。
  systemd からは PATH に Windows のフォルダが無いので、`/mnt/c/Users/*/AppData/Local/Microsoft/WindowsApps/pwsh.exe`
  なども探す）。unit は install.sh が書く。`Restart=always`。
- 確認: systemd 経由で鍵 2 本が見え、`ssh -T git@github.com` が通った。このとき `~/.ssh/known_hosts` に github.com を足した。

## docker でイメージが取れない

`~/.docker/config.json` が無いと docker は PATH の `docker-credential-secretservice` を自動で使う。Windows の
Rancher Desktop の `/mnt/c/Program Files/Rancher Desktop/resources/resources/linux/bin` が WSL の PATH に入って
いて、libsecret が無いので exit 127。`auths` に Docker Hub の空の項目を置くと自動で選ばなくなる（ホストに置いた）。

## devc（開発コンテナを LazyVim で）

- 公式の devcontainer CLI 0.91.0（npm、`~/.local`）。ラベル `devcontainer.local_folder` と
  `devcontainer.config_file` は VS Code と同じなので同じコンテナを共有する（VS Code 側からは未確認）。
- 試験用の devcontainer.json（node:24-bookworm、remoteUser node）で確認したこと: 作成、initializeCommand と
  postCreateCommand、サブフォルダから実行したときの作業フォルダ、コンテナ内の `ssh-add -l`（エージェントを
  再起動しても見える）、Neovim 0.12.6、LazyVim のプラグインと treesitter のパーサー、OSC 52、stop と再起動。
- tree-sitter 0.27.2 は bookworm（glibc 2.36）で `GLIBC_2.39` の警告を出すが動く。
- ODM-Poser・astraxgo の実物はまだ devc で作っていない（初回は Playwright などで時間がかかる）。

## 残っていること

- 開いている端末と VS Code の WSL ウィンドウを開き直す（`SSH_AUTH_SOCK` のパスが変わった）。
- ODM-Poser・astraxgo で `devc` → VS Code の「コンテナーで再度開く」が同じコンテナを使うか。
- ODM-Poser・astraxgo の変更をそれぞれのリポジトリでコミットする。
- LazyVim の言語の Extras（TypeScript・Astro・Tailwind・Python）を `:LazyExtras` で選ぶか。
