# キーの一覧（WezTerm・Windows Terminal・Neovim・PowerToys・COSMIC）

自宅（Windows + WezTerm、USB SSD の Fedora COSMIC + WezTerm）と職場（Windows Terminal + Ubuntu の WSL）で、
同じ指の動きになるようにそろえた。キーボードは US 配列。

## 方針

- **Win / Super キーは端末で使わない**: Windows・PowerToys・COSMIC が使うので、ぶつからない
- **Ctrl+Alt+/ で WezTerm のキーの一覧**が透かしで出る（自宅の Windows。もう一度で消す。中身はこのファイルの「WezTerm」の表）
- **Leader は Ctrl+Space**（WezTerm）。押して離してから 1 秒以内に次のキー。Leader → `?` で一覧、Leader → Space でコマンド検索
- **Ctrl+h/j/k/l で移動、Alt+h/j/k/l で大きさ**。WezTerm のペインと Neovim のウィンドウの境目を意識しない
  （smart-splits.nvim + `.config/wezterm/glue/nav.lua`。WSL・SSH の先の Neovim でも同じ）
- **Windows Terminal と同じキー**（Ctrl+Shift+C/V/T/W、Alt+Shift+-/=、Alt+矢印）も WezTerm で効く。
  Windows Terminal には Leader（2 段のキー）が無いので、職場ではこちらを使う
- **日本語入力の切り替えは Alt+`**（Windows の IME の既定。Fedora の fcitx5 も同じにした）。どの端末でも使わない
- **CapsLock は単独で Esc、押したままで Ctrl**（kanata。使えない所の代わりは [work-fallbacks.md](work-fallbacks.md)）

## WezTerm

| キー | 動き |
|---|---|
| Ctrl+h/j/k/l | ペインを移動（Neovim の中ではウィンドウ、端に着いたら隣のペイン。隣が無ければキーをそのまま送る＝シェルの Ctrl+L など） |
| Alt+h/j/k/l | ペインの大きさ（Neovim の中ではウィンドウの大きさ。ウィンドウが 1 つならペイン） |
| Alt+矢印 / Alt+Shift+矢印 | ペインを移動 / 大きさ（Windows Terminal と同じ。Neovim には渡さない） |
| Alt+Shift+- / Alt+Shift+= | 下に / 右に分割（Windows Terminal と同じ） |
| Alt+Shift+z | ペインを最大化（もう一度で戻す） |
| Ctrl+Shift+C / V | コピー / 貼り付け |
| Ctrl+Shift+T / W / N | タブ / ペインを閉じる / 窓 |
| Ctrl+Tab / Ctrl+Shift+Tab | 次 / 前のタブ |
| Alt+1..9（Ctrl+Alt+1..9） | タブを番号で |
| Ctrl+Shift+P | WezTerm のコマンド パレット |
| Ctrl+Shift+F | 検索 |
| Ctrl+Shift+↑ / ↓ | 前 / 次のプロンプトへ（シェルが OSC 133 を出す: `.config/zsh/wezterm.zsh`、`windows/profile.ps1`） |
| Shift+PageUp / PageDown | スクロール |
| Ctrl+= / Ctrl+- / Ctrl+0 | 文字の大きさ |
| Alt+Enter / F11 | 全画面 |
| Ctrl+クリック | リンクを開く |

### Leader（Ctrl+Space）の後

| キー | 動き | | キー | 動き |
|---|---|---|---|---|
| `-` | 下に分割 | | `w` | ワークスペースとプロジェクト（harbor） |
| `\` `\|` | 右に分割 | | `W` | 動いているワークスペース |
| `z` | 最大化 | | `d` | WSL・SSH のドメインをワークスペースとして開く |
| `x` | ペインを閉じる | | `s` | セッションを保存 |
| `p` / `P` / `!` | ペインを選ぶ / 入れ替える / 新しいタブへ | | `r` | セッションを戻す |
| `m` | 大きさを変えるモード（h/j/k/l、Esc で終わり） | | `(` / `)` | 前 / 次のワークスペース |
| `=` | 文字の大きさのモード（k/j/r） | | `q` | 全部保存して終わる |
| `c` | 新しいタブ | | `t` | 配色を選ぶ（lantern） |
| `n` / `b` | 次 / 前のタブ | | `f` / `F` | フォント / 文字の大きさを選ぶ |
| `,` | タブの名前 | | `o` | 不透明度 |
| `<` / `>` | タブを左 / 右へ | | `g` | GPU |
| `l` | 起動先（ドメイン・シェル） | | `a` | スリープさせない（PowerToys Awake。無ければ Windows の仕組み / systemd-inhibit） |
| `[` | コピーモード（vi 風） | | `e` | いまのフォルダをエクスプローラー / ファイルマネージャで開く |
| `/` | 検索 | | `u` | 画面の URL を選んで開く |
| `y` | 画面の文字を選んでコピー | | `B` | 背景画像の切り替え（`~/Pictures/wezterm/` に画像があるとき） |
| `R` | 設定の読み直し | | `D` | デバッグ表示 |
| `?` | キーの一覧 | | Space | コマンドを検索して実行 |
| Ctrl+Space | Ctrl+Space をそのまま送る（LazyVim の補完など） | | Ctrl+h/j/k/l | そのまま送る（隣にペインがあってもシェルの Ctrl+K を使う） |

## Leader の代わりの 1 回で押すキー（WezTerm と Windows Terminal の両方）

Windows Terminal には Leader（2 段のキー）が無いので、よく使う Leader の操作は **Alt+Shift+＜Leader の後のキー＞**
でもできるようにした。WezTerm でも同じキーが効くので、職場で WezTerm が使えなくても指の動きは同じ。

| キー | 動き | WezTerm の Leader |
|---|---|---|
| Alt+Shift+- / Alt+Shift+= | 下に / 右に分割 | `-` / `\` |
| Alt+Shift+z | 最大化 | `z` |
| Alt+Shift+x | ペインを閉じる | `x` |
| Alt+Shift+c | 新しいタブ | `c` |
| Alt+Shift+n / Alt+Shift+b | 次 / 前のタブ | `n` / `b` |
| Alt+Shift+r | タブの名前 | `,` |
| Alt+Shift+, / Alt+Shift+. | タブを左 / 右へ | `<` / `>` |
| Alt+Shift+l | 起動先（Windows Terminal は新しいタブのメニュー） | `l` |
| Alt+Shift+[ | コピーモード（Windows Terminal はマーク モード） | `[` |
| Alt+Shift+/ | 検索 | `/` |

ワークスペース・セッション（harbor）、ペインを選ぶ、URL を選ぶ、などは Windows Terminal に同じ機能が無い。

## Windows Terminal（`windows/terminal/dotfiles.json`）

WezTerm に近づけた: 配色（Catppuccin Mocha）・フォント・余白（4, 6, 4, 4）・四角のカーソル・スクロールバー・
閉じるときに確かめない・履歴 20000 行。既定のキーに、WezTerm とそろえるものを足した: 上の Alt+Shift のキー、
Ctrl+Shift+↑/↓（前 / 次のプロンプト）、Alt+1..9（タブ）。分割（Alt+Shift+- / =）、移動（Alt+矢印）、大きさ（Alt+Shift+矢印）、コピー・貼り付けは
Windows Terminal の既定のまま。Ctrl+h/j/k/l と Alt+h/j/k/l は Neovim とシェルに渡す（Windows Terminal は
Neovim が動いているかを判断できないため。Neovim の中のウィンドウ移動は同じキーで動く）。
閉じたときのタブとペインは、次に開いたとき戻る（`firstWindowPreference: persistedWindowLayout`）。

## 素の Neovim と VS Code（LazyVim のキーから生成）

LazyVim の全キーを `scripts/genkeys.sh` で書き出し、次を作る（手で直すのは代用表 `scripts/genkeys-map.lua` だけ）。
キーごとの対応は [keys/coverage.md](../keys/coverage.md)。

- プラグインなしの Neovim（職場で `lazyvim` が無いとき）と VS Code の中の vscode-neovim: `.config/nvim/lua/vanilla/generated.lua`
- VSCodeVim と Which Key: `.config/vscode/generated-keys.json`
- 代わりが無い Space のキーは「このキーは使えません」と出る
- VS Code の外側のキー（移動・大きさ・分割）は `windows/vscode/keybindings.json`
- Zed は手で管理した `keymap.json`（生成しない。`coverage.md` で差を確かめる）

## Zed（自宅は第三の予備、職場は Neovim が通らなかったとき。`.config/zed/keymap.json`）

pridees/zed-vim-keymapping（LazyVim の既定に近いキー）から AI のキーを外し、LazyVim に足したキーを入れた。
`Space` が Leader で、`Space Space`（ファイル）、`Space e`（ファイルの一覧）、`Space s g`（検索）、`Space c a/r/f`
（コード アクション・名前の変更・整形）、`H`/`L`（前 / 次のタブ）、`gd`/`gr` などは LazyVim と同じ。
早見表: https://pridees.github.io/zed-vim-keymapping/（AI のキーは載っているが、ここでは外してある）

| キー | 動き |
|---|---|
| Ctrl+h/j/k/l | ペインを移動（端末のパネルの中でも） |
| Alt+h/j/k/l | ペインの大きさ（ノーマルモード・端末）。挿入・ビジュアルモードの Alt+j/k は行の移動 |
| Ctrl+w H/J/K/L | ペインの入れ替え（Zed の Vim の既定） |
| Ctrl+/ | 端末のパネル（LazyVim と同じ） |

## Neovim（LazyVim に足したもの）

| キー | 動き |
|---|---|
| Ctrl+h/j/k/l | ウィンドウを移動。端に着いたら WezTerm の隣のペインへ（WezTerm の外では止まる） |
| Alt+h/j/k/l | ウィンドウの大きさ。ウィンドウが 1 つなら WezTerm のペインの大きさ |
| Ctrl+w H/J/K/L | ウィンドウの入れ替え（Vim の既定。`<leader><leader>` は LazyVim のファイル検索なので使わない） |

ビジュアルモード・挿入モードの Alt+j/k（行の移動）は LazyVim の既定のまま。

## PowerToys（自宅。職場は許可が出たら）

| キー | 機能 | 兼ね合い |
|---|---|---|
| Alt+Space | PowerToys Run | 端末では使っていない |
| Win+Alt+Space | コマンド パレット | |
| Ctrl+Space | Peek（ファイルのプレビュー） | エクスプローラーとデスクトップでしか反応しないので、WezTerm の Leader とぶつからない（PowerToys のソースで確認） |
| Win+Shift+F | Find My Mouse | 既定の「左 Ctrl を 2 回」は Ctrl を多く使う Neovim・端末で誤って出るので変えた（`windows/lib/keyboard.ps1`） |
| Win+Shift+/ | ショートカット ガイド | |

WezTerm の起動先（`WezTerm - PowerShell`、`WezTerm - <WSL のディストロ>`）はスタートメニューに入るので、
PowerToys Run・コマンド パレット・Windows の検索から名前で開ける（`setup-*.ps1` のステップ `shortcuts`）。

## COSMIC（USB SSD の Fedora）

COSMIC の既定のキーは Super＋… と Alt+Tab・Alt+F4 だけなので、WezTerm・Neovim とはぶつからない。
変えたのは Super+T（端末）を WezTerm にしたことだけ（`linux/install-home.sh` のステップ `cosmic`）。
日本語入力は fcitx5 で Alt+`（既定の Ctrl+Space は Leader とぶつかるので外した）。

## CapsLock

単独で押して離すと Esc、押したまま他のキーと使うと Ctrl（`.config/kanata/kanata.kbd`。Windows と Linux で同じ）。
Keychron の側で同じ割り当て（`LCTL_T(KC_ESC)`）にしてもよい。キーボードが先に Esc / Ctrl に変えて送るので、
kanata は何もしない（二重にはならない）。ノート PC の内蔵キーボードでは kanata が効く。
