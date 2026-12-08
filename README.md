# dotfiles

Windows（PowerShell 7・Windows Terminal・WezTerm・winget）と Linux（Fedora の WSL / USB SSD の COSMIC、職場の Ubuntu の WSL）の設定。
zsh（antidote・starship・zoxide・eza）、LazyVim（開発コンテナの中でも: `devc`）、WezTerm（sravioli のプラグイン、Neovim とのペイン移動、
WSL のドメイン、セッションの保存）、Claude Code と Codex（切り替えは `ai`）、端末フォント HackGen Console NF、CapsLock（kanata）。

プラグインとツールは**公開から 7 日経った版だけ**を使う（サプライチェーン対策。[docs/cooldown.md](docs/cooldown.md)）。

**入口は自宅用と職場用で別のファイル**（取り違えの事故を防ぐ）。設定は原則同じだが、職場用は開発に最低限要る端末と
エディタのセットと、申請して許可が出たものだけを入れる（[docs/work-fallbacks.md](docs/work-fallbacks.md)）。
このリポジトリは自分の設定なので、職場の機密（会社名・社内の URL・申請の中身など）は書かない。

## Windows

```powershell
winget install --exact --id Git.Git --source winget
git clone https://github.com/qwaxgo/dotfiles.git $HOME\.dotfiles
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup-home.ps1   # 自宅
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup-work.ps1   # 職場（許可の表を聞く）
pwsh -File $HOME\.dotfiles\windows\update-home.ps1                                # 更新（7 日待ち。職場は update-work.ps1）
```

詳細は [docs/windows.md](docs/windows.md)。

## Linux（WSL でもネイティブでも、ディストロの中で）

Fedora（WSL / USB SSD の COSMIC）と Ubuntu LTS（職場の WSL）。ディストロは先に入れておく。

```bash
sudo dnf install -y git        # Ubuntu は sudo apt install -y git
git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles
~/.dotfiles/linux/install-home.sh                            # 自宅: 全部（WSL/ネイティブで要るものだけ）
~/.dotfiles/linux/install-work.sh                            # 職場（Ubuntu の WSL）: 最低限と許可が出たものだけ
MIGRATE_FROM=archlinux ~/.dotfiles/linux/install-home.sh     # WSL: 旧ディストロから設定も移す（SSH 鍵は Windows の ~/.ssh から登録）
~/.dotfiles/linux/install-home.sh link                       # ~ へのリンクだけ
~/.dotfiles/linux/install-terminal.sh                        # 端末エミュレーターだけ（フォントと WezTerm。ほかのリポジトリから使う用）
~/.dotfiles/linux/update-home.sh                             # 更新（7 日待ち。職場は update-work.sh）
~/.dotfiles/fedora/portable-usb.sh                      # USB SSD の Fedora をほかの PC でも起動できるように
```

ステップ: `base locale fonts zsh link lazyvim ai docker devc windows migrate keys wsl native wezterm kanata cosmic`
（`windows`・`migrate`・`keys`・`wsl` は WSL だけ、`fonts`・`native`・`wezterm`・`kanata`・`cosmic` はネイティブだけ）。
本体は `linux/core/`（直接は実行しない）。`fedora/install.sh` は `linux/install-home.sh` を呼ぶだけ（前の手順のまま使える）。

## 資料

- [docs/usage.md](docs/usage.md): Linux の手順の詳細
- [docs/windows.md](docs/windows.md): Windows の手順の詳細
- [docs/keybindings.md](docs/keybindings.md): キーの一覧（WezTerm・Windows Terminal・Neovim・PowerToys・COSMIC）
- [docs/cheatsheet-plan.md](docs/cheatsheet-plan.md): キーの一元管理とチートシートの透かしの計画（Windows・Fedora 横断）
- [docs/work-fallbacks.md](docs/work-fallbacks.md): 職場で許可が出なかったときの代わり
- [docs/cooldown.md](docs/cooldown.md): 更新を 7 日遅らせる仕組み
- [docs/fedora-plan.md](docs/fedora-plan.md): 計画と判断の理由
- [CHANGELOG.md](CHANGELOG.md): 変更の記録
