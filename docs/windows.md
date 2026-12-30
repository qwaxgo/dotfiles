# Windows のセットアップと更新

PowerShell 7・Windows Terminal・WezTerm・Neovim（LazyVim）・winget のアプリ・HackGen Console NF・キー配置を、
clone してスクリプトを 1 回実行するだけで作る。管理者は要らない。

## 初めて

Windows PowerShell（最初から入っているもの）で:

```powershell
winget install --exact --id Git.Git --source winget
git clone https://github.com/qwaxgo/dotfiles.git $HOME\.dotfiles
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup-home.ps1
```

自宅のほかの PC（ノート PC など）は `windows/bootstrap-home.ps1` が Git・clone か pull・setup-home.ps1 をまとめてやる（手順書: [laptop.md](laptop.md)）。

職場では別の入口 `setup-work.ps1` を使う（取り違えの事故を防ぐため、入口もアプリの一覧も別のファイル。
開発に最低限要るものだけ入れ、ほかは許可が出るまで入れない。[work-fallbacks.md](work-fallbacks.md)）:

```powershell
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup-work.ps1
```

PowerShell 7 が無ければ入れて、続きは PowerShell 7 で実行する。何度実行してもよい。初めの実行で
`~/.config/dotfiles/profile.json` に自宅 / 職場を書き、次からは食い違う入口を実行すると止まる（本当に切り替えるときだけ、
そのファイルを消してから）。本体の `windows/lib/setup-core.ps1` は直接は実行しない。

| オプション | 入口 | 意味 |
|---|---|---|
| `-Allow nvim,lazyvim,wezterm` | 職場 | 使ってよいものを足す（項目は `allow.json`。付けなければ表を 1 つずつ聞く） |
| `-NoWizard` | 職場 | 許可の表を聞かない（今の `profile.json` のまま） |
| `-With creative,games,hardware` | 自宅 | 任意のアプリも入れる（`windows/packages-home.psd1`） |
| `-Only terminal,pwsh` / `-Skip packages` | 両方 | 一部だけ / 飛ばす |

ステップ（この順）:

| ステップ | すること |
|---|---|
| `profile` | 自宅 / 職場を `~/.config/dotfiles/profile.json` に |
| `packages` | winget のアプリ（自宅は `windows/packages-home.psd1`: core・ssh・tools（Tera Term・サクラエディタ・DuckDB・LogExpert も）・powertoys・dev・apps・drivers。職場は `windows/packages-work.psd1`: core（端末・シェル・エディタの最低限。Neovim は `nvim` の許可）・ssh・tools（Tera Term・サクラエディタ・DuckDB・LogExpert。それぞれ許可があれば）・powertoys・work（GitHub CLI・Rancher Desktop・Zoom・VS Code・Zed。許可があれば。Zed は `nvim` の許可が無いときだけ）。両方: ssh（WinSCP・WinSSH-Pageant）。Microsoft 365 のアプリは会社の管理なので入れない）。WezTerm は winget ではなく GitHub の nightly の zip を `%LOCALAPPDATA%\Programs\WezTerm` に（`lib/wezterm.ps1`。winget の nightly はハッシュが合わなくなる）。自宅の一覧の `Requires` に書いたアプリは、その機器がある PC だけ（PhysX は NVIDIA の GPU、NZXT CAM は NZXT の USB 機器） |
| `fonts` | HackGen Console NF（`pins/releases.json` の版を sha256 を確かめて、自分のユーザーに）。職場は allow に `font` があるときだけ。無ければ `nerdfont` の許可で CaskaydiaCove Nerd Font Mono（winget-font）、それも無ければ Cascadia Mono。代わりのときは日本語を Windows 標準の BIZ UDゴシックで補う。Nerd Font が入らなければ目印 `~/.config/dotfiles/no-nerd-font` を置く（eza・starship・LazyVim はアイコンなし） |
| `links` | `~/.config/wezterm`・`%LOCALAPPDATA%\nvim` を dotfiles に（ジャンクション）。職場の nvim は `nvim` の許可があるときだけ |
| `pwsh` | `$PROFILE` に `windows/profile.ps1` を読む 1 行を書く（前のものは `~/.dotfiles-backup` へ）。実行ポリシーを RemoteSigned に |
| `terminal` | Windows Terminal の設定に `windows/terminal/dotfiles.json` を足す（WezTerm に近づける: 既定は PowerShell 7、フォント、Catppuccin Mocha、余白・カーソル、Leader の代わりの Alt+Shift のキー、前のタブを戻す。ほかの設定は残す。前の設定は `~/.dotfiles-backup` へ） |
| `shortcuts` | WezTerm の起動先（PowerShell、WSL のディストロごと）をスタートメニューに。PowerToys Run・コマンド パレットから開ける |
| `ssh` | WinSSH-Pageant をサインイン時に起動（WinSCP が Windows の ssh-agent の鍵を Pageant 経由で使う）。ssh-agent サービスが止まっていれば案内（`lib/ssh.ps1`） |
| `powertoys` | Find My Mouse を Win+Shift+F に（[keybindings.md](keybindings.md)）。職場は AI を使う「高度な貼り付け」を止める |
| `capslock` | CapsLock を単独で Esc / 押したままで Ctrl（kanata、無理なら PowerToys。[work-fallbacks.md](work-fallbacks.md)） |
| `wezterm` | WezTerm のプラグインをロックの版に |
| `nvim` | LazyVim のプラグインを `lazy-lock.json` の版で入れる。職場で `lazyvim` の許可が無ければプラグインなしの設定（目印 `~/.config/dotfiles/vanilla-nvim`） |
| `vscode` | VS Code の設定（自動更新を切る。職場は送信と組み込みの AI も）・キー・拡張（`pins/vscode-extensions.json` の版。`lib/vscode.ps1`） |
| `zed` | Zed の設定に `.config/zed/settings.json` を混ぜ（AI・自動更新・送信を切る）、キー `.config/zed/keymap.json`（LazyVim に近いキー）を置く。Zed が入っているときだけ（`lib/zed.ps1`） |
| `cheatsheet` | 自宅だけ。`Ctrl+Alt+/` で WezTerm のキーの一覧を透かしで出す / 消す常駐スクリプト（`windows/overlay/cheatsheet.ps1`）を、サインインで起動するように登録する |
| `wsl` | WSL のディストロがあるか（Linux 側は WSL の中で `linux/install-home.sh` / `install-work.sh`） |
| `capslock-admin` | （`-Only` で指定したときだけ。管理者）Scancode Map で CapsLock → Ctrl |

## 更新

```powershell
pwsh -File $HOME\.dotfiles\windows\update-home.ps1            # ふだん（職場は update-work.ps1）
pwsh -File $HOME\.dotfiles\windows\update-home.ps1 -DryRun    # 何が更新されるかだけ
pwsh -File $HOME\.dotfiles\windows\update-home.ps1 -Bump      # 自宅だけ: ロックも 7 日前の版に新しくする
```

ステップ: `pull bump winget fonts kanata wezterm nvim vscode`。職場の winget の更新は `Microsoft.WinGet.Client` を使うので、
許可 `winget-client` があるときだけ（無ければ飛ばす）。考え方は [cooldown.md](cooldown.md)。

## ファイル

| パス | 役割 |
|---|---|
| `windows/setup-home.ps1` / `setup-work.ps1` | セットアップの入口（自宅 / 職場） |
| `windows/update-home.ps1` / `update-work.ps1` | 更新の入口（自宅 / 職場） |
| `windows/lib/setup-core.ps1` / `update-core.ps1` | セットアップ / 更新の本体（入口から呼ばれる。直接は実行しない） |
| `windows/lib/*.ps1` | 共通（`common`）、winget と 7 日待ち（`winget`）、WezTerm 本体（`wezterm`）、フォント、Windows Terminal とスタートメニュー（`terminal`）、CapsLock と PowerToys（`keyboard`）、WinSSH-Pageant（`ssh`）、Zed（`zed`）、VS Code（`vscode`） |
| `windows/sandbox/run.ps1` | セットアップを Windows サンドボックス（まっさらな Windows）で通しで試す（`-Work -Allow nvim,lazyvim`、`-Only packages` など。結果は `%LOCALAPPDATA%\dotfiles\sandbox\`） |
| `windows/packages-home.psd1` / `packages-work.psd1` | winget のアプリ（自宅 / 職場。職場はアプリごとに要る許可も） |
| `allow.json` | 職場の許可の表（項目と説明。答えは各 PC の `profile.json` だけ） |
| `windows/profile.ps1` | PowerShell 7 のプロファイル（PSReadLine・starship・zoxide・端末との連携）。zsh に合わせて、行の編集は Emacs 風（Ctrl+A/E/K/U/W/Y。貼り付けは端末の Ctrl+Shift+V）、予測は打った後ろに薄く 1 つ（→ で受け入れ）、↑↓ は打ちかけの文字を含む履歴の探索、履歴はほかの PowerShell と共有（プロンプトのたびに読み込む）、`ls`・`ll` は eza（画面に出すときだけ。パイプの途中とスクリプトでは Get-ChildItem）、Esc 2 回で行の頭に `sudo`、`extract`・`clipcopy`・`clippaste`、履歴 10000 件。Nerd Font が無い（目印 `~/.config/dotfiles/no-nerd-font`）と eza と starship はアイコンなし。足すソフトは無い |
| `windows/terminal/dotfiles.json` | Windows Terminal に足す設定 |
| `windows/vscode/keybindings.json` | VS Code のキー（setup が置く） |
| `.config/wezterm/` | WezTerm（Windows と Fedora の両方） |
| `.config/kanata/kanata.kbd` | CapsLock（Windows と Fedora の両方） |
| `%LOCALAPPDATA%\dotfiles\` | 入れた版の記録（`installed.json`）、winget の新しい版を初めて見た日時（`winget-seen.json`）、kanata |
