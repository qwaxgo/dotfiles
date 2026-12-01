# Fedora 移行計画（WSL とネイティブ / ポータブル USB SSD）

Arch（WSL）から Fedora へ移る計画。WSL の Fedora と、USB SSD に入れて持ち歩くネイティブの Fedora を、
同じ dotfiles とスクリプトで作る。進んだらチェックボックスを更新し、変更は `CHANGELOG.md` に書く。

## 目的

- 開発コンテナ（VS Code Dev Containers）の環境をそのまま引き継ぐ。コンテナの定義は各リポジトリの
  `.devcontainer/` にあるので、ホストに Docker と 6 つの設定（下記）があれば作り直すだけで戻る。
- ホストの設定は dotfiles から 1 回のスクリプトで再現する。ディストロを替えても SSH の設定は要らない。
- WSL でもネイティブでも、エディタは LazyVim、シェルは zsh（antidote・starship・zoxide・eza）。

## 決めたこと

| 項目 | 決定 | 理由 |
|---|---|---|
| SSH 鍵 | Windows の ssh-agent に置き、WSL へは wsl2-ssh-agent で中継（systemd ユーザー unit。ソケットは `$XDG_RUNTIME_DIR/wsl2-ssh-agent/agent.sock`、PowerShell は 7 を `.local/bin/wsl2-ssh-agent-pwsh` 経由で） | 再起動してもパスフレーズ不要。どのディストロからも同じ鍵。コンテナへは VS Code が転送、devc はソケットのフォルダをマウント。Windows PowerShell 5.1 は `-Command -` で長い行を壊すので使えない |
| 開発コンテナを LazyVim で | `devc`（`.local/bin/devc`）: 公式の devcontainer CLI でコンテナを作り、中に Neovim を入れてホストの LazyVim 設定を写して開く | VS Code と同じ `devcontainer.json`・同じコンテナを使え、リポジトリ側の変更が要らない。LSP などはコンテナのツールで動く |
| ripgrep（VS Code の拡張機能） | Todo Tree などは VS Code の外で入れた rg を使う。開発コンテナは `devcontainer.json` の `todo-tree.ripgrep.ripgrep: /usr/bin/rg`（apt）、WSL は VS Code サーバーのマシン設定に同じもの（ステップ `devc`） | 拡張機能は VS Code 同梱の rg を `vscode-ripgrep` / `@vscode/ripgrep` で探すが、今の VS Code には無い。Windows のユーザー設定（`rg.exe`）はリモートにも効くので、リモート側で上書きする。LazyVim も同じ rg |
| ネイティブの SSH | デスクトップのエージェント（GNOME の gcr-ssh-agent など）をそのまま使う | 追加の設定が要らない |
| 日本語化 | `LANG=ja_JP.UTF-8`、Noto CJK、`langpacks-ja`、タイムゾーン Asia/Tokyo（WSL は Windows に従う） | |
| ホームのフォルダ名 | 英語のまま（Desktop, Downloads, ...） | 端末で扱いやすい。`user-dirs.locale` で改名の確認も出さない |
| シェルの出力 | 英語のまま（`.zshrc` の `LANG=en_US.UTF-8`） | もとの方針。エラーを検索しやすい |
| エディタ | LazyVim（Neovim 0.11 以上）。設定は `.config/nvim`、配色は starship と同じ Catppuccin Mocha | |
| 端末のフォント | HackGen Console NF（ネイティブは /usr/local/share/fonts、WSL は Windows にユーザー単位で入れる） | 日本語が全角幅にそろう等幅で、Nerd Fonts のアイコン入り |
| AI の CLI | Claude Code（公式インストーラ）と Codex（npm、置き場所は `~/.local`）。`ai` コマンドで既定を切り替え（`ai use claude|codex`） | どちらも同じ起動方法で使え、ログインは `~/.claude` と `~/.codex` にある |
| WSL のクリップボード | Windows の win32yank.exe（Neovim が自動で使う） | clip.exe は日本語が化ける |
| Docker | 既に使えればそのまま（Docker Desktop の WSL 統合など）。無ければ docker-ce。WSL では `~/.docker/config.json` を置く | 開発コンテナ用。Podman は `remoteUser` の UID まわりで詰まりやすい。config.json が無いと Windows の PATH にある Rancher Desktop の `docker-credential-secretservice` を自動で使って pull が失敗する |
| RPM Fusion | ネイティブのみ。free と nonfree、ffmpeg の入れ替え、@multimedia | WSL では要らない |
| 日本語入力 | ネイティブのみ。Mozc と SKK。GNOME は ibus、それ以外（KDE など）は fcitx5（`IM=` で変更可） | GNOME は ibus が組み込み |
| 時計 | ネイティブは RTC を現地時刻にする（`timedatectl set-local-rtc 1`） | Windows とのデュアルブートでずれない。Windows 側を UTC にする方法は、USB SSD を挿す PC ごとにレジストリ設定が要るので採らない |
| ポータブル化 | 全ドライバ入りの initramfs、EFI のフォールバック起動、GRUB メニュー表示、USB の省電力オフ、休止状態オフ | ほかの PC でも起動させるため |
| ディスク操作 | スクリプトでは一切しない。分割は Anaconda、データ用 SSD のマウントは GNOME ディスク / KDE パーティションマネージャで手動。スクリプトは結果だけ確かめる | 消してはいけないディスクを誤って消さないため |

## ファイル

| パス | 役割 |
|---|---|
| `fedora/install.sh` | Fedora 内（WSL / ネイティブ）で実行するセットアップ。ステップ: `base locale fonts zsh link lazyvim ai docker devc windows migrate keys wsl native`。`windows`（ssh-agent サービス・HackGen Console NF・win32yank）、`migrate`（旧ディストロの設定）、`keys`（鍵を Windows の ssh-agent へ）は WSL から Windows のコマンドを呼ぶ。`link windows keys wsl` は移行前の Arch でも動く（`SKIP_OS_CHECK=1`、パッケージは pacman） |
| `docs/usage.md` | セットアップ手順（使う人向け） |
| `fedora/portable-usb.sh` | ネイティブ（USB SSD）専用。ステップ: `check initramfs efi grub drivers system data` |
| `.zshrc` `.zsh_plugins.txt` | 共通。開発コンテナにもコピーされる（下の「制約」） |
| `.zshenv` | WSL の `SSH_AUTH_SOCK`（VS Code のサーバーにも渡るよう、非対話シェルでも読まれる所） |
| `.config/zsh/*.zsh` | ホスト専用: `ssh-agent.zsh`（エージェントの選択）、`wsl.zsh`（`BROWSER`） |
| `.config/nvim/` | LazyVim |
| `.config/starship.toml` | プロンプト |
| `.local/bin/` | `ai`（Claude Code と Codex の切り替え）、`devc`（開発コンテナの中で LazyVim）、`wsl2-ssh-agent-pwsh`（wsl2-ssh-agent が使う PowerShell 7）、`weather_cache.sh`、`dnf_check_updates.sh`（Arch 用 `pacman_check_updates.sh` は移行後に消す） |

ホストから開発コンテナにマウントするもの（ODM-Poser の `devcontainer.json`）: `~/.claude`、`~/.config/gh`、
`~/.config/git`、`~/.ssh/known_hosts`、`~/.ssh/config`、`~/.zshrc`・`~/.zsh_plugins.txt`。

### 制約: `.zshrc` は開発コンテナでも使われる

ODM-Poser の `.devcontainer/setup_zsh.sh` はこのリポジトリを `~/.dotfiles` に clone し、`.zshrc` と
`.zsh_plugins.txt` だけをコピーする。その際 `keychain` と `/mnt/c/` を含む行を消し、`--icons` を
`--icons=auto` にする。だから `.zshrc` には:

- ホスト専用の設定を書かない（`.config/zsh/*.zsh` か、リポジトリ外の `~/.zshrc.local` へ）
- ツールは `command -v` で確かめてから使う（コンテナに nvim は無い、など）
- 複数行のブロックの中に上の 2 語を書かない（その行だけ消えて構文が壊れる）

## 手順 A: WSL（今の PC。Arch から移る）

- [ ] A1. Arch で、開発コンテナの中にしかないデータを退避する（`~/.claude.json` は ODM-Poser では
      `CLAUDE_CONFIG_DIR` で永続化済み。qwaxgodotcom 側のコンテナは要確認）
- [ ] A1b. Arch で先に wsl2-ssh-agent に切り替える（docs/usage.md の 0）:
      `SKIP_OS_CHECK=1 ~/src/dotfiles/fedora/install.sh link windows keys wsl`。`wsl --shutdown` 後、
      Arch とコンテナで `ssh-add -l`・`ssh -T git@github.com`。これで Fedora の `keys` は「登録済み」になる
- [ ] A2. Arch のバックアップ（PowerShell）: `wsl --export archlinux D:\backup\arch.tar`
- [ ] A3. Fedora の WSL ディストロを自分で入れてユーザーを作る（`wsl --install FedoraLinux-43` など）
- [ ] A4. Fedora の中で（旧ディストロ名は `wsl.exe -l -v` で確かめる）:
      `sudo dnf install -y git && git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles`
      `MIGRATE_FROM=archlinux ~/.dotfiles/fedora/install.sh`（UAC の確認と鍵のパスフレーズを聞かれる）
- [ ] A5. `wsl --terminate FedoraLinux-43` して開き直し、確かめる:
      `echo $SHELL`、`ssh-add -l`（Windows の鍵が見える）、`ssh -T git@github.com`、`nvim`、`docker version`、
      `ai status`（claude と codex の版）
- [x] A6b. 開発コンテナを LazyVim で使う `devc`（試験用の node:24-bookworm のコンテナで、作成・鍵・Neovim・
      LazyVim のプラグイン導入まで確認。2026-12-01）
- [ ] A6. プロジェクトを `~/src/` に clone し、VS Code の「WSL: Connect to WSL using Distro」で Fedora に繋いで
      「Reopen in Container」。コンテナ内で `ssh-add -l`、`git push --dry-run`、各リポジトリの build
- [ ] A7. 1〜2 週間使って問題なければ `wsl --unregister archlinux`。`.zshrc.local`（keychain）と
      `pacman_check_updates.sh`、`.config/zsh/ssh-agent.zsh` の keychain の分岐を消す

## 手順 B: ネイティブ（USB SSD: 起動用 500GB / データ用 1TB）

- [ ] B1. Fedora Media Writer でインストール用 USB メモリを作る（Workstation か KDE）
- [ ] B2. **内蔵ディスクを外すか BIOS で無効にする**（Anaconda が内蔵ディスクの EFI パーティションを
      使うと、USB SSD だけでは起動しなくなる）。USB SSD 2 台を挿して、インストール用 USB から起動
- [ ] B3. Anaconda の「インストール先」で**起動用 500GB だけ**を選び、手動パーティション設定:
      `/boot/efi` 600MiB（EFI）、`/boot` 1GiB（ext4）、残りを btrfs（`/` と `/home`）。データ用 1TB は触らない
- [ ] B4. 起動後: このリポジトリを `~/.dotfiles` に clone して `~/.dotfiles/fedora/install.sh`
      （RPM Fusion・Mozc・SKK・時計まで入る）。再起動
- [ ] B5. `~/.dotfiles/fedora/portable-usb.sh`。最後の `data` でウィザードを開き、データ用 1TB を
      `/data` に「起動時にマウント」、オプションに `nofail,x-systemd.device-timeout=10s`
- [ ] B6. 内蔵ディスクを戻し、BIOS の起動順で USB SSD を選んで起動。別の PC でも起動を試す。
      Windows を起動して時計がずれていないことも確かめる
- [ ] B7. SSH: GNOME のエージェントに `ssh-add`（鍵はバックアップから。Windows の鍵は使えない）

## 未検証・要確認（このリポジトリを作った時点）

スクリプトは開発コンテナ（Debian）で書いたもので、Fedora の上ではまだ一度も動かしていない。
構文チェック（`bash -n`、`zsh -n`）、`fedora/install.sh link` を一時的な HOME で動かす確認、`ai` の切り替えの
動作確認（claude のみ入った環境）だけ済み。Fedora の上で試すには docs/usage.md の「コンテナで試す」。

- パッケージ名: `google-noto-sans-mono-cjk-vf-fonts`、`tree-sitter-cli`、`python3-neovim`、`eza`、
  `man-pages-ja` が Fedora 43 にあるか（無ければ `--skip-unavailable` で飛ばされ、警告が出る）
- lazygit の COPR（`dejan/lazygit`）がまだ配布されているか
- `migrate`: `wsl.exe -d <旧> -- tar ... | tar x` のバイナリが interop を通して壊れないか
- `keys`: `ssh-add.exe` のパスフレーズ入力が WSL の端末から通るか、`ssh-add.exe -l` の指紋（SHA256）と
  `ssh-keygen -lf` の指紋の書式が一致して登録済みを飛ばせるか
- Arch での `link windows keys wsl`（`pkg` の pacman 分岐、Arch の WSL で systemd が有効か）
- winget の ID: `equalsraf.win32yank`
- HackGen: リリースの zip 名（`HackGen_NF_v*.zip`）と中のファイル名（`HackGenConsoleNF-*.ttf`）、
  Windows へのユーザー単位の登録（HKCU）で Windows Terminal から選べるか
- `ai`: Claude Code の公式インストーラ（`claude.ai/install.sh`）が `~/.local/bin` に入れるか、
  npm の prefix を `~/.local` にしても既存の npm の使い方とぶつからないか
- wsl2-ssh-agent: unit は install.sh が書く（2026-12-01 に Fedora 45 の WSL で鍵が見えることを確認）。pwsh.exe は
  ストア版（WindowsApps）で確認。winget の `Microsoft.PowerShell`（Program Files）からも systemd 経由で動くか
- devc: ODM-Poser・astraxgo の実物のコンテナを devc で作れるか（Playwright などで時間がかかる）、devc で作った
  コンテナを VS Code の「コンテナーで再度開く」が同じものとして使うか、tree-sitter の GLIBC_2.39 の警告（bookworm は
  2.36。パーサーは作れた）、Windows Terminal で OSC 52 のコピーが効くか
- `wsl --list --online` での Fedora の名前（`FedoraLinux-43` と仮定）
- WSL で `systemctl --user` が使えるか（使えなければ `.config/zsh/ssh-agent.zsh` の rc 起動に落ちる）
- `portable-usb.sh` の `disk_of`（LUKS・btrfs のサブボリュームを辿れるか）

## 後回し

- `weather_cache.sh` の定期実行（systemd ユーザータイマー）。starship の `custom.weather` が使う
- starship の `custom.winget`（PowerShell 前提で Linux では動かない）を消すか WSL 用に直す
- LazyVim の Extras（`:LazyExtras` で選ぶと `.config/nvim/lazyvim.json` ができるのでコミット）と
  `lazy-lock.json` のコミット
- ネイティブで、Neovim のノーマルモードに戻ったら IME をオフにする設定
- dotfiles の管理を chezmoi に移すか（今はシンボリックリンク）
