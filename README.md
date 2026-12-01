# dotfiles

zsh（antidote・starship・zoxide・eza）、LazyVim（開発コンテナの中でも: `devc`）、Claude Code と Codex（切り替えは `ai`）、端末フォント HackGen Console NF、Fedora のセットアップスクリプト。

## Fedora のセットアップ（WSL でもネイティブでも、Fedora の中で）

ディストロ（WSL の Fedora、または USB SSD に入れた Fedora）は先に入れておく。

```bash
sudo dnf install -y git
git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles
~/.dotfiles/fedora/install.sh                            # 全部（WSL/ネイティブで要るものだけ）
MIGRATE_FROM=archlinux ~/.dotfiles/fedora/install.sh     # WSL: 旧ディストロから設定と SSH 鍵も移す
~/.dotfiles/fedora/install.sh link                       # ~ へのリンクだけ
~/.dotfiles/fedora/portable-usb.sh                       # USB SSD の Fedora をほかの PC でも起動できるように
```

ステップ: `base locale fonts zsh link lazyvim ai docker devc windows migrate keys wsl native`
（`windows`・`migrate`・`keys`・`wsl` は WSL だけ、`fonts`・`native` はネイティブだけ）。

手順の詳細は [docs/usage.md](docs/usage.md)、計画と判断の理由は [docs/fedora-plan.md](docs/fedora-plan.md)、変更の記録は [CHANGELOG.md](CHANGELOG.md)。
