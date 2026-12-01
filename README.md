# dotfiles

Windows（PowerShell 7・Windows Terminal・WezTerm・winget）と Linux（Fedora の WSL / USB SSD の COSMIC、職場の Ubuntu の WSL）の設定。
zsh（antidote・starship・zoxide・eza）、LazyVim（開発コンテナの中でも: `devc`）、WezTerm（sravioli のプラグイン、Neovim とのペイン移動、
WSL のドメイン、セッションの保存）、Claude Code と Codex（切り替えは `ai`）、端末フォント HackGen Console NF、CapsLock（kanata）。

プラグインとツールは**公開から 7 日経った版だけ**を使う（サプライチェーン対策。[docs/cooldown.md](docs/cooldown.md)）。

## Windows

```powershell
winget install --exact --id Git.Git --source winget
git clone https://github.com/qwaxgo/dotfiles.git $HOME\.dotfiles
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup.ps1          # 自宅
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup.ps1 -Work    # 職場
pwsh -File $HOME\.dotfiles\windows\update.ps1                                       # 更新（7 日待ち）
```

詳細は [docs/windows.md](docs/windows.md)。

## Linux（WSL でもネイティブでも、ディストロの中で）

Fedora（WSL / USB SSD の COSMIC）と Ubuntu LTS（職場の WSL）。ディストロは先に入れておく。

```bash
sudo dnf install -y git        # Ubuntu は sudo apt install -y git
git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles
~/.dotfiles/linux/install.sh                            # 全部（WSL/ネイティブで要るものだけ）
MIGRATE_FROM=archlinux ~/.dotfiles/linux/install.sh     # WSL: 旧ディストロから設定と SSH 鍵も移す
~/.dotfiles/linux/install.sh link                       # ~ へのリンクだけ
~/.dotfiles/linux/update.sh                             # 更新（7 日待ち）
~/.dotfiles/fedora/portable-usb.sh                      # USB SSD の Fedora をほかの PC でも起動できるように
```

ステップ: `base locale fonts zsh link lazyvim ai docker devc windows migrate keys wsl native wezterm kanata cosmic`
（`windows`・`migrate`・`keys`・`wsl` は WSL だけ、`fonts`・`native`・`wezterm`・`kanata`・`cosmic` はネイティブだけ）。
`fedora/install.sh` は `linux/install.sh` を呼ぶだけ（前の手順のまま使える）。

## 資料

- [docs/usage.md](docs/usage.md): Linux の手順の詳細
- [docs/windows.md](docs/windows.md): Windows の手順の詳細
- [docs/keybindings.md](docs/keybindings.md): キーの一覧（WezTerm・Windows Terminal・Neovim・PowerToys・COSMIC）
- [docs/work-fallbacks.md](docs/work-fallbacks.md): 職場で許可が出なかったときの代わり
- [docs/cooldown.md](docs/cooldown.md): 更新を 7 日遅らせる仕組み
- [docs/fedora-plan.md](docs/fedora-plan.md): 計画と判断の理由
- [CHANGELOG.md](CHANGELOG.md): 変更の記録
