# Windows のセットアップと更新

PowerShell 7・Windows Terminal・WezTerm・Neovim（LazyVim）・winget のアプリ・HackGen Console NF・キー配置を、
clone してスクリプトを 1 回実行するだけで作る。管理者は要らない。

## 初めて

Windows PowerShell（最初から入っているもの）で:

```powershell
winget install --exact --id Git.Git --source winget
git clone https://github.com/qwaxgo/dotfiles.git $HOME\.dotfiles
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup.ps1
```

職場では `-Work` を付ける（PowerToys などは許可が出るまで入れない。[work-fallbacks.md](work-fallbacks.md)）:

```powershell
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\setup.ps1 -Work
```

PowerShell 7 が無ければ入れて、続きは PowerShell 7 で実行する。何度実行してもよい。

| オプション | 意味 |
|---|---|
| `-Work` / `-Personal` | 職場 / 自宅（`~/.config/dotfiles/profile.json` に書く。次からは省略してよい） |
| `-Allow powertoys,kanata,wezterm,nvim,lazygit` | 職場で使ってよいもの |
| `-With creative,games,hardware` | 任意のアプリも入れる（`windows/packages.psd1`） |
| `-Only terminal,pwsh` / `-Skip packages` | 一部だけ / 飛ばす |

ステップ（この順）:

| ステップ | すること |
|---|---|
| `profile` | 自宅 / 職場を `~/.config/dotfiles/profile.json` に |
| `packages` | winget のアプリ（`windows/packages.psd1`。自宅: core・powertoys・dev・apps・drivers、職場: core・powertoys（許可があれば）） |
| `fonts` | HackGen Console NF（`pins/releases.json` の版を sha256 を確かめて、自分のユーザーに） |
| `links` | `~/.config/wezterm`・`%LOCALAPPDATA%\nvim` を dotfiles に（ジャンクション） |
| `pwsh` | `$PROFILE` に `windows/profile.ps1` を読む 1 行を書く（前のものは `~/.dotfiles-backup` へ）。実行ポリシーを RemoteSigned に |
| `terminal` | Windows Terminal の設定に `windows/terminal/dotfiles.json` を足す（既定は PowerShell 7、フォント、Catppuccin Mocha、キー、前のタブを戻す。ほかの設定は残す。前の設定は `~/.dotfiles-backup` へ） |
| `shortcuts` | WezTerm の起動先（PowerShell、WSL のディストロごと）をスタートメニューに。PowerToys Run・コマンド パレットから開ける |
| `powertoys` | Find My Mouse を Win+Shift+F に（[keybindings.md](keybindings.md)） |
| `capslock` | CapsLock を単独で Esc / 押したままで Ctrl（kanata、無理なら PowerToys。[work-fallbacks.md](work-fallbacks.md)） |
| `wezterm` | WezTerm のプラグインをロックの版に |
| `nvim` | LazyVim のプラグインを `lazy-lock.json` の版で入れる |
| `wsl` | WSL のディストロがあるか（Linux 側は WSL の中で `linux/install.sh`） |
| `capslock-admin` | （`-Only` で指定したときだけ。管理者）Scancode Map で CapsLock → Ctrl |

## 更新

```powershell
pwsh -File $HOME\.dotfiles\windows\update.ps1            # ふだん
pwsh -File $HOME\.dotfiles\windows\update.ps1 -DryRun    # 何が更新されるかだけ
pwsh -File $HOME\.dotfiles\windows\update.ps1 -Bump      # 自宅: ロックも 7 日前の版に新しくする
```

ステップ: `pull bump winget fonts kanata wezterm nvim`。考え方は [cooldown.md](cooldown.md)。

## ファイル

| パス | 役割 |
|---|---|
| `windows/setup.ps1` / `update.ps1` | セットアップ / 更新 |
| `windows/lib/*.ps1` | 共通（`common`）、winget と 7 日待ち（`winget`）、フォント、Windows Terminal とスタートメニュー（`terminal`）、CapsLock と PowerToys（`keyboard`） |
| `windows/packages.psd1` | winget のアプリ（グループ・プロファイル・職場の許可） |
| `windows/profile.ps1` | PowerShell 7 のプロファイル（PSReadLine・starship・zoxide・端末との連携） |
| `windows/terminal/dotfiles.json` | Windows Terminal に足す設定 |
| `windows/vscode/keybindings.json` | VS Code のキー（職場の代わり。手で足す） |
| `.config/wezterm/` | WezTerm（Windows と Fedora の両方） |
| `.config/kanata/kanata.kbd` | CapsLock（Windows と Fedora の両方） |
| `%LOCALAPPDATA%\dotfiles\` | 入れた版の記録（`installed.json`）、winget の新しい版を初めて見た日時（`winget-seen.json`）、kanata |
