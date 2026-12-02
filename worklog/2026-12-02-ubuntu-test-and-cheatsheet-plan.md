# 2026-12-02 Ubuntu の WSL で職場版を試す・チートシートの計画

## Ubuntu 24.04 の WSL で `install-work.sh`

- Fedora を `wsl --terminate` してから、試験用のディストロ `dotfiles-test`（Ubuntu 24.04.5）を
  `wsl --install -d Ubuntu-24.04 --name dotfiles-test --no-launch` で入れた。interop はそのまま（鍵は Windows の ssh-agent から使うだけ）
- 試験用ユーザーはパスワード無し・NOPASSWD の sudo。**sudo グループにも入れると `sudo -v` がパスワードを待って止まる**
  （`verifypw` は当たる規則がすべて NOPASSWD のときだけ聞かない）。グループから外して解決。dotfiles のバグではない
- 許可なし: 終了コード 0、約 1 分。zsh・starship・antidote・日本語化・wsl2-ssh-agent（Windows の鍵が見える）。
  lazyvim・ai・docker・devc は飛ばす。`keys` はディストロに鍵が無いと警告（想定どおり）
- `nvim,lazyvim,claude`: 終了コード 0、約 4 分。Neovim 0.12.6（ピン、`~/.local/bin`）、プラグイン 33 個、
  `~/.claude/settings.json` に Bedrock の env。2 回目は 1 分未満で同じ結果
- 見つけた問題: apt が推奨として古い neovim 0.9.5 を `/usr/bin/nvim` に入れていた（python3-pynvim の Recommends）。
  `pkg` を `--no-install-recommends` にし、lazyvim のステップで自動で入った apt の neovim を外すようにした。試験用ディストロで確認済み
- 試験用ディストロは残してある（消すなら `wsl --unregister dotfiles-test`）

## チートシートの透かし

- ユーザーの要望で、新しい計画 `docs/cheatsheet-plan.md` を作った（Windows・Fedora・各ソフト・OS を横断するので独立させた）。
  キーの定義を 1 か所に置いて各ソフトの設定を作る、キー 1 つで透かしを出す、COSMIC・Windows・PowerToys の既定のキーも載せる、
  実際の設定を読んでシートを変える。今あるのは WezTerm の Leader → `?` と LazyVim の which-key だけ
