# セットアップ手順（usage）

この dotfiles で Fedora を整える手順。WSL の Fedora と、USB SSD に入れたネイティブの Fedora の両方で、
同じ `linux/install-home.sh`（前の `fedora/install.sh` も同じものを呼ぶ）を使う。職場の Ubuntu（WSL）は別の入口
`linux/install-work.sh`（本体の `linux/core/` は同じ。1b）。Windows 側は [windows.md](windows.md)。なぜそうしたかは [fedora-plan.md](fedora-plan.md)。

- ディストロ（WSL の Fedora、または Fedora 本体）は先に自分で入れておく
- スクリプトは自分のユーザーで実行する（root では動かない。必要な所だけ `sudo` のパスワードを聞く）
- どのステップも何度実行してもよい。`~` の既存ファイルは `~/.dotfiles-backup/<日時>/` に退避してから置き換える

## 0. （移行前）今の WSL の Arch で wsl2-ssh-agent に切り替える

SSH 鍵を先に Windows の ssh-agent へ移しておくと、Fedora では鍵の作業が要らず、Arch と Fedora の
どちらからも（そして開発コンテナからも）同じ鍵が使える。keychain のエージェントが止まって
コンテナの push が通らなくなる問題もなくなる。Arch のターミナルで:

```bash
git clone https://github.com/qwaxgo/dotfiles.git ~/src/dotfiles   # あれば git -C ~/src/dotfiles pull
SKIP_OS_CHECK=1 ~/src/dotfiles/fedora/install.sh link windows keys wsl
```

- `link`: `~/.zshrc` などをこのリポジトリへのリンクにする（元のファイルは `~/.dotfiles-backup/` へ）。
  新しい `.zshrc` は wsl2-ssh-agent があればそれを使う。`~/.zshrc.local` に keychain の行があれば消す
  （残すと後から読まれて keychain のエージェントに戻る）
- `windows`: Windows の ssh-agent サービス（UAC の確認）、HackGen Console NF、win32yank
- `keys`: `~/.ssh` の鍵を Windows の ssh-agent へ（パスフレーズを鍵ごとに 1 回）
- `wsl`: wsl2-ssh-agent。`/etc/wsl.conf` に systemd が無ければ足して止まるので、Windows で
  `wsl --terminate archlinux` してからもう一度同じコマンド

終わったら Windows で `wsl --shutdown` して開き直し、`ssh-add -l` と `ssh -T git@github.com` で確かめる。
VS Code もつなぎ直すと、開発コンテナに転送されるのが wsl2-ssh-agent になる。

## 1. WSL の Fedora

### 1-1. 入れる

```bash
sudo dnf install -y git
git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles
MIGRATE_FROM=archlinux ~/.dotfiles/linux/install-home.sh
```

`MIGRATE_FROM` は旧ディストロの名前（`wsl.exe -l -v` で確かめる）。初めての PC なら付けない。

途中で聞かれること:

| いつ | 何を |
|---|---|
| 最初 | `sudo` のパスワード |
| ステップ `windows` | Windows の ssh-agent サービスを自動起動にする UAC の確認（初回だけ） |
| ステップ `keys` | SSH 鍵のパスフレーズ（鍵ごとに 1 回。Windows の ssh-agent が覚え、再起動後も聞かれない。0 で済ませていれば聞かれない） |

`migrate` で旧ディストロから持ってくるもの: `~/.claude`、`~/.codex`、`~/.config/ai`、`~/.config/gh`、
`~/.config/git`、`~/.ssh/config`、`~/.ssh/known_hosts`、`~/.zsh_history`。SSH 鍵は移さない:
ステップ `keys` が Windows の `~/.ssh`（`%USERPROFILE%\.ssh`）にある秘密鍵を全部 Windows の ssh-agent に入れる
（鍵の名前はスクリプトに書かない。登録済みの鍵は飛ばす）。鍵がディストロにしか無ければ、先に Windows の `~/.ssh` へコピーする。
プロジェクトは移さないので、`~/src/` などに `git clone` し直し、`.env` など追跡外のファイルは手で移す。

### 1-2. 仕上げ

1. Windows の PowerShell で `wsl --terminate FedoraLinux-43`（ディストロ名は自分のもの）して開き直す。
   ログインシェルの zsh と docker グループが有効になる
2. Windows Terminal を開き直し、設定 > Fedora のプロファイル > 外観 > フォントを **HackGen Console NF** にする
3. VS Code: 「WSL: Connect to WSL using Distro...」で Fedora を選び、プロジェクトを開いて「コンテナーで再度開く」

## 1b. 職場の Ubuntu LTS（WSL）

Windows 側を先に（[windows.md](windows.md) の `setup-work.ps1`）。WSL に Ubuntu を入れて、ユーザーを作ってから、Ubuntu の中で:

```bash
sudo apt install -y git
git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles
~/.dotfiles/linux/install-work.sh
```

Fedora と同じステップ（パッケージは apt。Neovim・starship・lazygit は `pins/releases.json` のリリースを入れる。
Ubuntu の fd・bat は名前が違うので `~/.local/bin` に `fd`・`bat` を作る）。端末は Windows Terminal（WezTerm の許可が
出たら WezTerm の WSL ドメイン）。更新は `~/.dotfiles/linux/update-work.sh`。

許可（allow）は、Windows 側の `setup-work.ps1` が書いた `profile.json` を読む。職場では最低限のもの（`linux/packages-work.sh`。
自宅の一覧は読まない）だけ入れ、Neovim は `nvim` の許可があるとき（`lazyvim` が無ければプラグインなしの設定）、lazygit・Claude Code・
Codex は許可があるときだけ（職場の Claude Code は会社の Amazon Bedrock を使う設定にする。リージョンと認証は会社の手順で）、devc は `nvim`・`lazyvim`・`rancher` の全部があるときだけ。Docker Engine は入れない（コンテナは
Rancher Desktop の WSL 統合）。詳しくは [work-fallbacks.md](work-fallbacks.md)。Windows 側に `profile.json` が無いときは
`install-work.sh` が許可の表を聞く。この PC が自宅として設定してあると（`profile.json` が home）、`install-work.sh` は止まる。

## 2. ネイティブの Fedora（USB SSD: 起動用 500GB / データ用 1TB）

### 2-1. インストール（Anaconda。ディスクの操作はここだけ、手で）

1. Fedora Media Writer でインストール用 USB メモリを作る（**Fedora COSMIC**。デスクトップは COSMIC を使う）
2. **内蔵ディスクを外すか、BIOS で無効にする**。こうしないと Anaconda が内蔵ディスクの EFI パーティションを
   使い、USB SSD だけ持ち出しても起動しなくなる
3. インストール先で**起動用 500GB だけ**を選び、手動パーティション設定:
   `/boot/efi` 600MiB（EFI システムパーティション）、`/boot` 1GiB（ext4）、残りを btrfs（`/` と `/home`）。
   データ用 1TB はここでは触らない

### 2-2. セットアップ

```bash
sudo dnf install -y git
git clone https://github.com/qwaxgo/dotfiles.git ~/.dotfiles
~/.dotfiles/linux/install-home.sh   # 終わったら再起動（入力メソッドと kanata のグループのため）
~/.dotfiles/fedora/portable-usb.sh   # ほかの PC でも起動できるように
```

`portable-usb.sh` の最後（ステップ `data`）で、GNOME ディスク（KDE はパーティションマネージャ）を開くか聞く。
データ用 1TB を次のように設定してから Enter を押すと、設定が正しいかを確かめる:

- 必要なら初期化（ext4 か btrfs、ラベル `DATA`）
- マウントオプション: 「システム起動時にマウント」を ON、マウントポイント `/data`
- オプションに `nofail,x-systemd.device-timeout=10s` を足す（データ用 SSD を挿していなくても起動が止まらない）

### 2-3. 仕上げ

1. 端末は WezTerm（ステップ `wezterm`。Super+T で開く: ステップ `cosmic`）。フォントは設定済み
2. 日本語入力: COSMIC（と KDE）は fcitx5。`fcitx5-configtool` で Mozc と SKK を足す。切り替えは Alt+`
   （ステップ `native` が設定。Windows と同じ）。GNOME は 設定 > キーボード > 入力ソース に「日本語 (Mozc)」「日本語 (SKK)」
3. CapsLock は単独で Esc / 押したままで Ctrl（kanata。ステップ `kanata`）。ログインし直すと効く
   （`systemctl --user status kanata`）
4. 内蔵ディスクを戻し、BIOS の起動メニューで USB SSD を選んで起動する。ほかの PC でも試す
5. Windows を起動して、時計がずれていないことを確かめる（Fedora は RTC を現地時刻で持つ設定にしてある）
6. SSH 鍵はデスクトップのエージェントに `ssh-add`（鍵はバックアップから。Windows の ssh-agent は使えない）

## 3. ステップと環境変数

```bash
~/.dotfiles/linux/install-home.sh                # このマシンに要るステップを全部（職場は install-work.sh）
~/.dotfiles/linux/install-home.sh zsh link       # 指定したステップだけ
```

| ステップ | 内容 | WSL | ネイティブ |
|---|---|:-:|:-:|
| `base` | 更新と共通パッケージ | ○ | ○ |
| `locale` | 日本語化（ロケール・Noto CJK・langpacks-ja）。ホームのフォルダ名は英語のまま | ○ | ○ |
| `fonts` | HackGen Console NF。職場で `font` が無ければ `nerdfont` の許可で Cascadia Mono の Nerd Font 版と Noto Sans Mono CJK（ディストロのパッケージ）。WSL は Windows 側のフォントを見るだけ。Nerd Font が無ければ目印 `~/.config/dotfiles/no-nerd-font`（アイコンなし） | ○（目印だけ） | ○ |
| `zsh` | antidote・starship・zoxide・eza、ログインシェルを zsh に | ○ | ○ |
| `link` | dotfiles を `~` にリンク | ○ | ○ |
| `lazyvim` | Neovim（Ubuntu はピンのリリース）・LazyVim・lazygit（ピンのリリース）、プラグインを `lazy-lock.json` の版で。職場で `lazyvim` が無ければ Neovim とプラグインなしの設定 | ○ | ○ |
| `ai` | Claude Code・Codex・切り替えコマンド `ai` | ○ | ○ |
| `docker` | Docker Engine（既に使えれば飛ばす）。WSL では Windows 側の認証ヘルパーを使わない `~/.docker/config.json` | ○ | ○ |
| `devc` | devcontainer CLI と `devc`（開発コンテナの中で LazyVim。下の 5）。WSL では VS Code の Todo Tree が dnf の rg を使う設定 | ○ | ○ |
| `windows` | Windows 側: ssh-agent サービス（フォント・win32yank・PowerShell 7 は Windows の `setup-*.ps1`。無ければ知らせる） | ○ | |
| `migrate` | 旧ディストロから設定（`MIGRATE_FROM` があるときだけ） | ○ | |
| `keys` | Windows の `~/.ssh` の秘密鍵を全部 Windows の ssh-agent へ（鍵の名前はスクリプトに書かない。登録済みは飛ばす） | ○ | |
| `wsl` | wsl2-ssh-agent（Windows の鍵を WSL へ中継。PowerShell 7 で動かす） | ○ | |
| `native` | RPM Fusion・コーデック・Mozc と SKK（fcitx5 の切り替えは Alt+`）・RTC を現地時刻に（Fedora だけ） | | ○ |
| `wezterm` | WezTerm（Fedora: 作者の COPR の nightly、Ubuntu: 作者の apt リポジトリの nightly。どちらもビルドから 7 日経った版）とプラグイン | | ○ |
| `kanata` | CapsLock を単独で Esc / 押したままで Ctrl（uinput の権限と systemd のユーザーサービス） | | ○ |
| `cosmic` | COSMIC の Super+T を WezTerm に | | ○ |

端末エミュレーターだけ（フォントと WezTerm）を入れるときは `~/.dotfiles/linux/install-terminal.sh`（中身は `fonts wezterm`。
ほかのリポジトリ、たとえば AI ラボの設定から呼ぶ用）。GPU の無いリモートデスクトップ（xrdp）では、セッションの環境変数に
`WEZTERM_REMOTE_DESKTOP=1` を入れると、WezTerm が CPU で描き、点滅とアニメーションを止める。

| 環境変数 | 意味 |
|---|---|
| `MIGRATE_FROM=<ディストロ>` | `migrate` の移行元（SSH 鍵は移さない） |
| `SKIP_OS_CHECK=1` | Fedora 以外（移行前の Arch）でも動かす。使ってよいのは `link windows keys wsl` だけ |
| `IM=ibus` / `IM=fcitx5` | 日本語入力の仕組み（既定: GNOME は ibus、それ以外（COSMIC・KDE）は fcitx5） |
| `FORCE=1` | ピンの版と同じでも入れ直す（Neovim・starship・lazygit・kanata・HackGen など） |

## 4. Claude Code と Codex の切り替え（`ai`）

```bash
ai                    # 既定のほう（最初は claude）を起動。引数はそのまま渡る
ai use codex          # 既定を codex に（~/.config/ai/default に保存）
ai claude -c          # その場だけ claude で（-c は claude の「続きから」）
AI_CLI=codex ai       # 環境変数でその場だけ codex
ai status             # 既定と、それぞれの版
ai update             # 両方を更新（claude update と npm）
```

ログイン: `claude` は初回起動時、`codex` は `codex login`。ログイン情報はそれぞれ `~/.claude` と `~/.codex`
（`migrate` で旧ディストロから持ってこられる）。

## 5. 開発コンテナを LazyVim で使う（`devc`）

`.devcontainer/` のあるリポジトリ（`~/workspace/ODM-Poser` など）の中で:

```bash
devc                  # コンテナを起動し（無ければ作り）、中で LazyVim を開く
devc src/foo.ts       # ファイルを開く（devc nvim src/foo.ts も同じ）
devc sh               # 中で zsh
devc exec npm run dev # 中でコマンド
devc rebuild          # 作り直す（devcontainer.json や Dockerfile を変えたとき）
devc stop / status    # 止める / 状態
```

- コンテナは公式の devcontainer CLI が作る。VS Code の Dev Containers と同じ `devcontainer.json` を読み、
  同じラベルを付けるので、**devc で作ったコンテナを VS Code の「コンテナーで再度開く」でもそのまま使える**
  （逆も可）。リポジトリ側は何も変えなくてよい
- SSH 鍵: devc はホストの wsl2-ssh-agent のソケットのフォルダを `/tmp/host-ssh-agent` にマウントする。
  コンテナを作るときにしか付けられないので、**VS Code が作ったコンテナでは `devc rebuild` するまで鍵が見えない**
  （VS Code の中では VS Code が転送するので、どちらで作っても VS Code では使える）。先に devc で作るのがおすすめ
- Neovim と tree-sitter は初回にコンテナの `~/.local` へ入る（GitHub のリリース）。LazyVim の設定はホストの
  `~/.config/nvim` を毎回写す（コンテナの中で設定を直しても次の devc で戻る）。プラグインはコンテナの中に入り、
  作り直すと入れ直しになる
- クリップボード: コピーは OSC 52 で Windows Terminal へ。貼り付けは端末の Ctrl+Shift+V
- ripgrep: Todo Tree などの拡張機能は VS Code 同梱の rg（vscode-ripgrep）を見つけられない（今の VS Code には
  拡張機能が探す場所に無い）。開発コンテナは各リポジトリの `devcontainer.json` で `todo-tree.ripgrep.ripgrep` を
  `/usr/bin/rg`（Dockerfile の apt の rg）にする。WSL で開いた VS Code はステップ `devc` が VS Code サーバーの
  マシン設定（`~/.vscode-server/data/Machine/settings.json`）に同じ設定を入れる。どちらも Windows のユーザー設定
  （Windows の `rg.exe` を指す）より優先される。LazyVim とシェルも同じ `rg` を使う

## 6. 確かめる

```bash
echo $SHELL                 # /usr/bin/zsh
ssh-add -l                  # WSL: Windows の ssh-agent の鍵が見える
ssh -T git@github.com       # Hi qwaxgo!
nvim                        # LazyVim が開く（:checkhealth で不足を確かめる）
ai status                   # claude と codex の版
devcontainer --version      # devcontainer CLI
docker version              # Server まで表示される
locale                      # LANG は en_US.UTF-8（シェル）。システムは ja_JP.UTF-8（localectl）
```

## 7. 困ったとき

| 症状 | 対処 |
|---|---|
| `ssh-add -l` が空（WSL） | Windows の PowerShell で `ssh-add -l`。空なら `ssh-add $env:USERPROFILE\.ssh\<鍵>`。見えるなら `systemctl --user status wsl2-ssh-agent` |
| `ssh-add -l` が `communication with agent failed`（WSL） | wsl2-ssh-agent が PowerShell を動かせていない。`journalctl --user -u wsl2-ssh-agent` に PowerShell の構文エラーが出ていれば Windows PowerShell 5.1 で動いている: `install.sh windows wsl`（PowerShell 7 を入れて unit を直す） |
| 開発コンテナで鍵が見えない | VS Code: WSL ウィンドウを開き直す（VS Code は起動時の `SSH_AUTH_SOCK` を使う）。devc: `devc rebuild` |
| イメージの取得が `error getting credentials` | Windows 側（Rancher Desktop など）の `docker-credential-*` を docker が使っている: `install.sh docker`（`~/.docker/config.json` を置く） |
| アイコンが豆腐（□）になる | 端末のフォントが HackGen Console NF になっていない |
| LazyVim のプラグインが入っていない | `nvim` を一度開くと続きが入る |
| 途中で止まった | 直してから同じコマンドをもう一度（済んだ所は飛ばす） |
| `~` のファイルが消えた | `~/.dotfiles-backup/<日時>/` にある |

## 8. 開発: Fedora のコンテナで試す（Docker のある所で）

WSL・systemd・デスクトップに関わらないステップだけを、使い捨ての Fedora で試せる:

```bash
docker run --rm -it -v ~/src/dotfiles:/dotfiles:ro fedora:43 bash -c '
  dnf install -y sudo && useradd -m -G wheel tester &&
  echo "tester ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/tester &&
  su - tester -c "/dotfiles/linux/install-home.sh base locale zsh link lazyvim ai"'
```

コンテナの中は WSL ではなく「ネイティブ」と判定される（`/.dockerenv` を見る）。読み取り専用で
マウントしているので、LazyVim の `lazy-lock.json` が書けないという警告は出てよい。
