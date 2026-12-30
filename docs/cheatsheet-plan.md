# キーの一元管理とチートシートの透かし（計画）

Windows・Fedora（ネイティブ・WSL）を横断して、エディタ・端末・OS の基本操作まで、キーを覚えなければいけない
ソフトすべてに効く仕組み。Fedora の計画（`docs/fedora-plan.md`）とは別に進める。進んだらこのファイルのチェックボックスを更新する。

## 目的

- **キー 1 つでチートシートを透かしで出す**（いま前にあるソフトの分。もう一度押すと消す）
- キーの定義は 1 か所に置き、各ソフトの設定とチートシートをそこから作る（一元管理）
- 自分で変えたキーだけでなく、OS とソフトの既定のキーも載せ、実際の設定を読んでシートを変える

## 今あるもの

2026-12-02 に調べた（ばらばらに定義していて、つながっていない）:

| ソフト | 今の一覧の出し方 | キーの定義の場所 |
| --- | --- | --- |
| WezTerm | Leader → `?`（chord プラグインの overlay。端末の中に出る） | `.config/wezterm/config/bindings.lua`・`plugins/init.lua` |
| Neovim（LazyVim） | which-key（Leader の後に少し待つ・`<leader>?`） | LazyVim の既定と `.config/nvim/lua/config/keymaps.lua` |
| Windows Terminal | 無い | `windows/terminal/dotfiles.json` |
| Zed | 無い（コマンド パレットだけ） | `.config/zed/keymap.json` |
| PowerToys・COSMIC・kanata・fcitx5 | 無い | `windows/lib/*.ps1`・`linux/core/install.sh`・各設定 |
| まとめ | 人が読む表 | `docs/keybindings.md`（手で書いている） |

## 手順

- [ ] K1. 共通のキーの定義（例 `keys/keys.toml`）: 「動き」ごとに、共通のキー（Ctrl+h/j/k/l の移動、Alt+h/j/k/l の
      大きさ、Leader の後 / Alt+Shift+同じキー など）と、ソフトごとの書き方・例外（Zed は無い、WT は Leader が無い）を書く
- [ ] K2. 生成: 定義から WezTerm の Lua の表・Windows Terminal の actions・Zed の keymap のうち自分で足した部分・
      `docs/keybindings.md` の表を作るスクリプト（入口から呼ぶ。冪等。生成物はコミットして、差があればチェックで落とす）。
      pridees のキーのように外から取り込んだものは、そのまま置いて上書き分だけ生成する
- [ ] K3. 既存の一覧を接着: WezTerm の Leader → `?` と which-key の説明文（`desc`）も同じ定義から作り、言葉をそろえる
- [ ] K4. 透かし: 共通のキー 1 つ（候補 Ctrl+Alt+/ など。今のキーとぶつからないものを `docs/keybindings.md` で確かめる）
  - 2026-12-30: Windows の簡易版を作った（`windows/overlay/cheatsheet.ps1`、`Ctrl+Alt+/`、WezTerm の分だけ、
    `docs/keybindings.md` の表を起動のたびに読む）。前のソフトで選ぶ・もう一度の調整・Linux は残り
      で、**いま前にあるソフトのチートシート**を半透明・最前面・クリックが通り抜ける窓で出す / もう一度で消す
  - Windows: 追加のソフトは入れない（職場でも使えるように）。PowerShell + WPF の窓（`AllowsTransparency`、
    `WS_EX_TRANSPARENT`）を常駐させ、ホットキーは `RegisterHotKey`。前の窓のプロセス名でシートを選ぶ
  - Linux（COSMIC・Wayland）: 最前面・通り抜けは layer-shell が要る。候補を調べる（COSMIC のアプレット、
    `wlr-layer-shell` を使う小さなツール）。WSL は Windows 側の透かしを使う
  - 端末の中（WezTerm・Neovim）は今の overlay / which-key でもよい。透かしはそれ以外のソフト用に始めて、後でそろえる
- [ ] K4b. OS とソフトそのもののキーも載せる: 自分で変えたキーだけでなく、**COSMIC・Windows・PowerToys の既定のキー**
      （例: Windows の Win+V・Win+Shift+S・仮想デスクトップ、PowerToys の各機能、COSMIC のタイル・ワークスペース）も
      シートに入れる。既定の一覧は定義ファイルに持ち、OS の版で変わったら直す
- [ ] K4c. 設定を読んでシートを変える: 表示のたびに（または変更を見張って）**実際の設定ファイルを読み**、変えたキー・
      消したキーをシートに反映する。読むもの: WezTerm（`wezterm show-keys --lua`）、Windows Terminal の `settings.json`、
      Zed の `keymap.json`、PowerToys の各機能の `settings.json`（`%LOCALAPPDATA%\Microsoft\PowerToys\`）と
      Keyboard Manager の割り当て、COSMIC の `~/.config/cosmic/com.system76.CosmicSettings.Shortcuts/`、
      Neovim（`nvim --headless` で `nvim_get_keymap` を出す）。読めないときは K1 の定義から出し、そう表示する
- [ ] K5. 職場: 透かしは自作のスクリプトだけで、送信も自動更新も無いので許可は要らない見込み。迷えば確かめる
      （`docs/work-fallbacks.md`）

