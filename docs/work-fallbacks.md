# 職場で許可が出なかったときの代わり

職場（Windows Terminal + Ubuntu の WSL）では、開発が本格的に始まるときに、PowerToys などをまとめて申請する。
通らなかったものは、Windows・Ubuntu の標準と VS Code で近いことをする。

使ってよいものは `~/.config/dotfiles/profile.json` に書く（`windows/setup.ps1 -Work -Allow ...` が書く。
WezTerm と Linux のスクリプトも同じファイルを読む）:

```json
{ "profile": "work", "allow": ["powertoys", "kanata", "wezterm", "nvim", "lazygit"] }
```

許可が出たら `pwsh -File ~\.dotfiles\windows\setup.ps1 -Work -Allow powertoys,kanata` のように足して、もう一度実行する。

| 申請するもの | allow の名前 | 通らなかったときの代わり |
|---|---|---|
| WezTerm | `wezterm` | Windows Terminal（setup.ps1 が配色・フォント・キーをそろえる。[keybindings.md](keybindings.md)）。セッションの保存は Windows Terminal の「前のタブを戻す」（設定済み）。ワークスペースは無い |
| Neovim | `nvim` | VS Code（`windows/vscode/keybindings.json` を足すと Ctrl+h/j/k/l・Alt+h/j/k/l・Alt+Shift+-/= が同じ）。Vim の操作がよければ拡張機能 Vim。Ubuntu の中は標準の `vim` |
| lazygit | `lazygit` | VS Code のソース管理、`git` |
| PowerToys | `powertoys` | 下の表 |
| kanata | `kanata` | 下の「CapsLock」 |

## PowerToys の機能ごと

| 機能 | 代わり |
|---|---|
| Awake（スリープさせない） | WezTerm の Leader → `a` は PowerToys が無くても動く（`glue/awake.ps1`。Windows の `SetThreadExecutionState`）。端末の外では `powercfg /requestsoverride`（管理者）か、電源の設定 |
| PowerToys Run・コマンド パレット | Windows の検索（Win キー → 名前）。WezTerm の起動先もスタートメニューに入っているので出てくる |
| Peek | エクスプローラーのプレビュー ウィンドウ（Alt+P） |
| Find My Mouse | 設定 > Bluetooth とデバイス > マウス > マウス ポインター > 「Ctrl キーを押すとポインターの位置を表示する」 |
| FancyZones | Windows のスナップ（Win+矢印、Win+Z） |
| Keyboard Manager | 下の「CapsLock」 |
| Text Extractor | Snipping Tool の「テキスト アクション」 |
| Color Picker | 無し（要るときはブラウザの開発ツール） |

## CapsLock（単独で Esc、押したままで Ctrl）

上から順に、使えるものを使う（`windows/lib/keyboard.ps1` の `Set-CapsLock` が自動で選ぶ）:

1. **kanata**（allow に `kanata`）: 自宅と同じ。Windows と Linux で同じ設定（`.config/kanata/kanata.kbd`）
2. **PowerToys の Keyboard Manager**（allow に `powertoys`。0.102 から）: CapsLock → Ctrl と、
   「単独で押したとき」（alone）→ Esc の 2 つの割り当て。**未検証**（同じキーに両方を付けたときの動き）。
   効かなければ Keyboard Manager の画面で、CapsLock の行の「Condition」を確かめる
3. **Scancode Map**（Windows の標準。管理者と再起動が要る）: `pwsh -File ~\.dotfiles\windows\setup.ps1 -Only capslock-admin` を
   管理者の PowerShell で。CapsLock → Ctrl だけ（単独で Esc にはならない。Esc は Ctrl+[ で代わりになる）
4. **Keychron のファームウェア**: Keychron Launcher（ブラウザ。https://launcher.keychron.com）か VIA で、
   CapsLock のキーを `Any` → `LCTL_T(KC_ESC)`（Mod-Tap: 押したままで左 Ctrl、単独で Esc）。設定はキーボードの中に
   残るので、どの PC に挿しても同じ。ソフトを入れる必要が無い。ノート PC の内蔵キーボードには効かない

Keychron と kanata（または PowerToys）を両方使ってもぶつからない: キーボードが先に Esc / Ctrl に変えて送るので、
kanata には CapsLock が来ない。内蔵キーボードの CapsLock だけを kanata が変える。

## Ubuntu（WSL）の中

WSL の中には GUI のキーの設定は無い（キーは Windows 側で変わる）。zsh・Neovim の設定は自宅と同じで、
版は 7 日待ち（`linux/install.sh`、`linux/update.sh`）。Neovim が使えないときは標準の `vim` を使う。
