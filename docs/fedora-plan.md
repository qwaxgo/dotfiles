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
| 日本語入力 | ネイティブのみ。Mozc と SKK。GNOME は ibus、それ以外（COSMIC・KDE）は fcitx5（`IM=` で変更可）。fcitx5 の切り替えは Alt+`（既定の Ctrl+Space は外す） | GNOME は ibus が組み込み。Alt+` は Windows の日本語 IME（US 配列）と同じ。Ctrl+Space は WezTerm の Leader と LazyVim が使う |
| デスクトップ（ネイティブ） | COSMIC。キーは Super+T を WezTerm にするだけ | COSMIC の既定のキーは Super と Alt+Tab・Alt+F4 だけで、端末のキー（Ctrl・Alt・Leader）とぶつからない |
| 端末 | 自宅は WezTerm（Windows と COSMIC）、職場は Windows Terminal（WezTerm は許可が出たら） | WezTerm は Neovim とのペイン移動・WSL のドメイン・セッションの保存ができる。Windows Terminal にもキーと見た目をそろえる |
| CapsLock | 単独で Esc、押したままで Ctrl。kanata（Windows・Linux で同じ設定）、使えなければ PowerToys の Keyboard Manager、Scancode Map、Keychron のファームウェア | Keychron でも内蔵キーボードでも同じに動く。Keychron で変えても kanata とは二重にならない |
| 更新 | プラグインとツールは公開から 7 日経った版だけ（docs/cooldown.md） | サプライチェーン攻撃は数日で見つかることが多い |
| 時計 | ネイティブは RTC を現地時刻にする（`timedatectl set-local-rtc 1`） | Windows とのデュアルブートでずれない。Windows 側を UTC にする方法は、USB SSD を挿す PC ごとにレジストリ設定が要るので採らない |
| ポータブル化 | 全ドライバ入りの initramfs、EFI のフォールバック起動、GRUB メニュー表示、USB の省電力オフ、休止状態オフ | ほかの PC でも起動させるため |
| ディスク操作 | スクリプトでは一切しない。分割は Anaconda、データ用 SSD のマウントは GNOME ディスク / KDE パーティションマネージャで手動。スクリプトは結果だけ確かめる | 消してはいけないディスクを誤って消さないため |

## ファイル

| パス | 役割 |
|---|---|
| `linux/install-home.sh` `install-work.sh` `update-home.sh` `update-work.sh` | Linux のセットアップと更新の入口（自宅 / 職場。取り違えを防ぐため別のファイル） |
| `linux/core/install.sh` `linux/core/update.sh` `linux/lib.sh` `linux/packages-home.sh` `packages-work.sh` | 本体（入口から呼ばれる）と共通、パッケージの一覧（自宅 / 職場）。`fedora/install.sh` は `linux/install-home.sh` を呼ぶだけ。ステップは下の旧 `fedora/install.sh` の説明に `wezterm kanata cosmic` を足したもの |
| `fedora/install.sh` | （互換）旧: Fedora 内（WSL / ネイティブ）で実行するセットアップ。ステップ: `base locale fonts zsh link lazyvim ai docker devc windows migrate keys wsl native`。`windows`（ssh-agent サービス・HackGen Console NF・win32yank）、`migrate`（旧ディストロの設定）、`keys`（鍵を Windows の ssh-agent へ）は WSL から Windows のコマンドを呼ぶ。`link windows keys wsl` は移行前の Arch でも動く（`SKIP_OS_CHECK=1`、パッケージは pacman） |
| `docs/usage.md` `docs/windows.md` | セットアップ手順（Linux / Windows） |
| `docs/keybindings.md` `docs/work-fallbacks.md` `docs/cooldown.md` | キーの一覧、職場の代わり、7 日待ちの仕組み |
| `windows/` | Windows のセットアップ（入口 `setup-home.ps1` / `setup-work.ps1`、本体 `lib/setup-core.ps1`）と更新（`update-home.ps1` / `update-work.ps1`）、PowerShell のプロファイル、winget のアプリ、Windows Terminal に足す設定 |
| `.config/wezterm/` | WezTerm（KevinSilvester/wezterm-config が土台。sravioli のプラグインは `plugins-lock.json` に固定。`glue/` は Neovim・PowerToys・システム情報とのつなぎ） |
| `.config/kanata/kanata.kbd` | CapsLock（Windows と Linux で同じ） |
| `scripts/cooldown.lua` `pins/releases.json` | 7 日待ちのロックとピンを作る / 当てる |
| `fedora/portable-usb.sh` | ネイティブ（USB SSD）専用。ステップ: `check initramfs efi grub drivers system data` |
| `.zshrc` `.zsh_plugins.txt` | 共通。開発コンテナにもコピーされる（下の「制約」） |
| `.zshenv` | WSL の `SSH_AUTH_SOCK`（VS Code のサーバーにも渡るよう、非対話シェルでも読まれる所） |
| `.config/zsh/*.zsh` | ホスト専用: `ssh-agent.zsh`（エージェントの選択）、`wsl.zsh`（`BROWSER`）、`wezterm.zsh`（OSC 7・OSC 133・WezTerm への通知） |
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

- [ ] B1. Fedora Media Writer でインストール用 USB メモリを作る（**Fedora COSMIC**。COSMIC デスクトップを使う）
- [ ] B2. **内蔵ディスクを外すか BIOS で無効にする**（Anaconda が内蔵ディスクの EFI パーティションを
      使うと、USB SSD だけでは起動しなくなる）。USB SSD 2 台を挿して、インストール用 USB から起動
- [ ] B3. Anaconda の「インストール先」で**起動用 500GB だけ**を選び、手動パーティション設定:
      `/boot/efi` 600MiB（EFI）、`/boot` 1GiB（ext4）、残りを btrfs（`/` と `/home`）。データ用 1TB は触らない
- [ ] B4. 起動後: このリポジトリを `~/.dotfiles` に clone して `~/.dotfiles/linux/install-home.sh`
      （RPM Fusion・fcitx5 の Mozc と SKK（切り替え Alt+`）・時計・WezTerm（COPR、7 日待ち）・kanata（CapsLock）・
      COSMIC の Super+T を WezTerm に、まで入る）。再起動（入力メソッドと uinput のグループのため）
- [ ] B5. `~/.dotfiles/fedora/portable-usb.sh`。最後の `data` でウィザードを開き、データ用 1TB を
      `/data` に「起動時にマウント」、オプションに `nofail,x-systemd.device-timeout=10s`
- [ ] B6. 内蔵ディスクを戻し、BIOS の起動順で USB SSD を選んで起動。別の PC でも起動を試す。
      Windows を起動して時計がずれていないことも確かめる
- [ ] B7. SSH: デスクトップのエージェントに `ssh-add`（鍵はバックアップから。Windows の鍵は使えない）。COSMIC に
      gcr-ssh-agent / gnome-keyring の SSH が入っているか確かめ、無ければ `.config/zsh/ssh-agent.zsh` の rc 起動
- [ ] B8. キーの確認（docs/keybindings.md）: WezTerm の Leader（Ctrl+Space）、Ctrl+h/j/k/l の Neovim とのペイン移動、
      Alt+` の日本語入力、CapsLock（タップで Esc・押したままで Ctrl）、COSMIC の Super+T

## 未検証・要確認（このリポジトリを作った時点）

スクリプトは開発コンテナ（Debian）で書いたもので、Fedora の上ではまだ一度も動かしていない。
構文チェック（`bash -n`、`zsh -n`）、`fedora/install.sh link` を一時的な HOME で動かす確認、`ai` の切り替えの
動作確認（claude のみ入った環境）だけ済み。Fedora の上で試すには docs/usage.md の「コンテナで試す」。

- パッケージ名: `google-noto-sans-mono-cjk-vf-fonts`、`tree-sitter-cli`、`python3-neovim`、`eza`、
  `man-pages-ja` が Fedora 43 にあるか（無ければ `--skip-unavailable` で飛ばされ、警告が出る）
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

### 2026-12-30 にノート PC の WSL（Fedora 45）で確かめたこと

Arch の無いまっさらな PC なので、手順 A のチェックボックス（今の PC を Arch から移る手順）は付けていない。

- 既定のシェルは zsh。systemd が PID 1 で `systemctl --user` が使え、wsl2-ssh-agent が動く（pwsh.exe はストア版）。
  鍵はまだ登録していないので `ssh-add -l` は空
- `google-noto-sans-mono-cjk-vf-fonts`・`tree-sitter-cli`・`python3-neovim`・`eza`・`man-pages-ja` が Fedora 45 にある
- Docker（クライアントもサーバーも 29.10.2）、`ai status`（claude 2.1.358・codex 0.179.0）、win32yank で日本語の往復
- Neovim 0.13.0 で LazyVim が指定する 23 言語の構文解析の部品が入る
- `wslg-session.service` は失敗の表示になる（pulse のリンクが既にあるため。DISPLAY・WAYLAND_DISPLAY は入る）

### 2026-12-01（3）で足したもの（Windows・WezTerm・7 日待ち）

確かめたこと: WezTerm（nightly 20261129）が設定を読み、HackGen が使え、Leader の表が出る。プラグインがロックの
commit になる。システム情報の取得（`glue/sysinfo.ps1`）。LazyVim がロックの版で入り、Mason のレジストリが
固定のタグになる。antidote v2.3.0 が `preset:… pin:…` の commit で clone する。winget の 7 日待ち（`update.ps1 -DryRun`）。
Windows Terminal の設定の足し方（今の設定のコピーで）。PowerShell のプロファイルの OSC 7 / 133。zsh の OSC 7 /
133 / DOTFILES_CMD。kanata の設定（`--check`）。Linux の `pin_fetch`（sha256）と fcitx5 の書き換え（Fedora の WSL で）。
`bash -n`・PowerShell 7 と 5.1 の構文。この PC での `setup.ps1` の実行（`$PROFILE` が読まれ STARSHIP_CONFIG・EDITOR が入る、
Windows Terminal の既定が PowerShell 7、kanata がサインイン時の起動に登録、Find My Mouse が 3）。

- WezTerm: 実際の GUI での Leader の表（記号のキー `|` `<` `!` `(` が Shift なしで効くか）、Ctrl+h/j/k/l の
  Neovim とのペイン移動（WSL の中の Neovim から OSC 1337 が WezTerm の ConPTY を通るか）、harbor のセッションの
  保存と復元（強制終了のときに `harbor/sessions` を作れなかった。setup-*.ps1 が先に作る）、mosaic のバーの表示、
  通知（DOTFILES_CMD）、Awake（PowerToys の settings.json を書き換えて切り替わるか）
- `windows/setup-home.ps1` / `setup-work.ps1` を通しで（まっさらな Windows、Windows PowerShell 5.1 から。`windows/sandbox/run.ps1`）。この PC では PowerShell 7 から
  全ステップを実行した（winget の導入中に呼んだ側のプロセスが終わることがあり、途中から 1 つずつ入れた。別プロセス化で直ったかは未確認）
- `windows/update-home.ps1` の winget の実際の更新（7 日後）、`Update-WinGetPackage -Version`
- PowerToys: Find My Mouse の `activation_method: 3`（PowerToys が開いているときに書き換えて効くか）、
  Keyboard Manager の CapsLock（同じキーに「常に Ctrl」と「単独で Esc」を付けたときの動き）
- kanata（Windows）: GUI 版がサインイン時に起動するか、IME（Alt+`）や Ctrl+Space とぶつからないか
- Ubuntu: Node.js の版（apt の 18）で codex が動くか、npm の版が古いと `min-release-age` を無視すること。
  確かめたこと（2026-12-02、Ubuntu 24.04.5 の WSL の試験用ディストロ、interop あり）: `install-work.sh` を許可なしで
  （終了コード 0、約 1 分。zsh・starship・antidote・日本語化・wsl2-ssh-agent で Windows の鍵が見える。許可の要るものは飛ばす）と
  `nvim,lazyvim,claude` で（約 4 分。Neovim 0.12.6 のピン、LazyVim のプラグイン 33 個、Claude Code の Bedrock の env）。
  2 回目は 1 分未満で同じ結果。`keys` はディストロに鍵が無いと警告を出す（鍵は Windows 側にあるので想定どおり）
- Fedora COSMIC: COPR の `wezfurlong/wezterm-nightly` の名前と `dnf repoquery --queryformat '%{buildtime}'`、
  `system_actions` の書式（`{ Terminal: "wezterm", }`）、fcitx5 の自動起動、kanata の uinput の権限、
  `portable-usb.sh` の `data` が COSMIC で開くディスクのアプリ
- `nvim_ui_send`（Neovim 0.12）で IS_NVIM が WezTerm に届くか
- 職場版（2026-12-01（4））: Zed の設定のキー（`disable_ai`・`agent.enabled`・`features.edit_prediction_provider`・
  `auto_update`・`telemetry`）が今の Zed で効くか。WinSCP から WinSSH-Pageant 経由で鍵が見えるか（OpenSSH のある PC で）。
  PowerToys の `enabled.AdvancedPaste = false` で高度な貼り付けが止まるか。Zed の keymap（Alt+h/j/k/l の
  `vim::ResizePane*`、AI を外したあとの Space のキー）。Windows Terminal の Alt+Shift+, / . / [ / / が日本語配列で効くか。
  職場の Claude Code が Bedrock（会社の AWS）で動くか。
  確かめたこと: サンドボックスで `setup-work.ps1 -Allow nvim,lazyvim,wezterm` を Windows PowerShell 5.1 から通しで
  （23.5 分、終了コード 0）。最低限のセットと Neovim・win32yank が入り、許可の無いもの（lazygit・PowerToys・gh・Rancher・
  Zoom・Zed・HackGen）は飛ばした。WezTerm（zip）が入り、LazyVim のプラグイン 34 個、WinSSH-Pageant はインストーラーが
  サインイン時の起動を登録する

## 別の計画

- キーの一元管理とチートシートの透かし（Windows・Fedora・各ソフト・OS を横断）: `docs/cheatsheet-plan.md`

## 後回し

- `weather_cache.sh` の定期実行（systemd ユーザータイマー）。starship の `custom.weather` が使う
- LazyVim の Extras（`:LazyExtras` で選ぶと `.config/nvim/lazyvim.json` ができるのでコミット）
- ネイティブで、Neovim のノーマルモードに戻ったら IME をオフにする設定
- dotfiles の管理を chezmoi に移すか（今はシンボリックリンク）
