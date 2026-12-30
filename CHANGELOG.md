# CHANGELOG

dotfiles の変更の記録（Claude の作業もここに書く）。新しいものを上に。

## 2026-12-30

- Windows の Neovim で構文解析の部品が作れなかったのを直した（自宅の一覧に C コンパイラ `BrechtSanders.WinLibs.POSIX.UCRT` を追加）
- `Ctrl+Alt+/` で WezTerm のキーの一覧を透かしで出す簡易版を追加（`windows/overlay/cheatsheet.ps1`、自宅の `setup-home.ps1` のステップ `cheatsheet`）
- 職場の Windows でも、`nvim` と `lazyvim` の許可があるときは C コンパイラ（WinLibs）を入れるようにした
- ノート PC の WSL の Fedora を確かめた結果を `docs/fedora-plan.md` に書いた
- VS Code のコマンドと Zed の操作名がすべて存在することを確かめた（`worklog/2026-12-30-remaining.md`）
- Nahimic はハードウェア依存なので一覧に入れないことを `windows/packages-home.psd1` のコメントに書いた

## 2026-12-29

- まっさらな PC の初回の導入で、`lazy-lock.json` の版の指定が途中で消えて最新のプラグインが入り（33 個中 15 個）、ロックも書き換わるのを直した（`.config/nvim/lua/config/lazy.lua`）
- HTTPS を検査するソフト（Avast など）がある PC で VS Code の拡張が入らないのを直した（導入の間だけ Windows の証明書ストアも使う `--use-system-ca`。失敗の理由も出す）
- vscode-neovim で分割・閉じる・タブなどのキーが効かないのを直した（VS Code のコマンドに割り当て）
- VS Code を予備のエディタとして追加（許可 `vscode`。自動更新を切り、職場は送信と組み込みの AI も切る）。拡張は `pins/vscode-extensions.json` の版（公開から 7 日）で入れ、職場は 1 つずつ許可。`cooldown.lua bump vscode` を追加
- LazyVim の全キーから、プラグインなしの Neovim・VS Code 用の設定を生成する仕組みを追加（`scripts/genkeys.sh`、代用表 `scripts/genkeys-map.lua`、対応表 `keys/coverage.md`）
- 職場の段階分け: Neovim は `nvim` だけでも入る（`lazyvim` が無ければプラグインなし）。Zed は `nvim` が通らないときだけ。`smart-splits` は個別の許可。自宅は Zed も入れる
- Windows のアプリを GPU・CPU に合わせて入れるようにした: `packages-home.psd1` の `Requires` に、要る機器を書く
  （`windows/lib/winget.ps1` の `Get-HardwareTags`）。NVIDIA の GPU が無い PC では PhysX を飛ばす
- NZXT CAM は NZXT の USB 機器がつながっている PC にだけ入れるようにした
- まっさらな Linux に `~/.local/bin` が無いと starship（と lazygit・kanata）の導入で止まるのを直した（`linux/lib.sh`）
- ノート PC のスタートメニューにあって一覧に無かった Ollama と ComfyUI（Comfy Desktop）を `packages-home.psd1` の `dev` に足した

## 2026-12-13

- ノート PC（自宅のほかの Windows）をデスクトップと同じにする `windows/bootstrap-home.ps1` と手順書 `docs/laptop.md` を足した:
  Git を入れて `~\.dotfiles` を clone（あれば pull。未コミットの変更があれば止まる）し、`setup-home.ps1 -With creative` を実行する。
  手順書には、Tailscale とリモート デスクトップでデスクトップを遠隔操作する手順も書いた
- デスクトップにあって一覧に無かった winget のアプリを `packages-home.psd1` に足した: CrystalDiskInfo（Shizuku Edition）・
  Bionic（LM Studio の Element Labs）・Zoom・Audacity（creative）

## 2026-12-10

- Linux のフォントも Windows と同じ 3 段にした（`step_fonts`）: `font` で HackGen、無ければ `nerdfont` でディストロの
  Cascadia Mono の Nerd Font 版と Noto Sans Mono CJK、どちらも無ければアイコンなし。目印は許可でなく、Nerd Font が実際に
  あるかで置く（WSL は Windows のフォントのフォルダを見る）。目印は `step_zsh` から `step_fonts` に移し、Windows の
  ユーザーのフォルダを読む `win_home` を `linux/lib.sh` に足した（profile.json の読み込みも使う）
- HackGen（許可 `font`）が通らなかった職場の代わりを足した: 新しい許可 `nerdfont` で CaskaydiaCove Nerd Font Mono（winget の
  フォントの置き場 `winget-font`。Nerd Fonts の作者のもの）を入れ、Windows Terminal は `CaskaydiaCove Nerd Font Mono, BIZ UDGothic`
  （日本語は Windows 標準の BIZ UDゴシック）。どちらも無ければ `Cascadia Mono, BIZ UDGothic` とアイコンなし（目印）。
  eza は `font` か `nerdfont` で入れる（packages-work.psd1 の Allow に「どれか 1 つ」の `'a|b'` を足した）。Windows の目印は
  許可でなく、Nerd Font が実際に入ったかで置く。update は CaskaydiaCove もほかのアプリと同じく 7 日待ってから
- 行の編集を zsh も PowerShell も Emacs 風にそろえた（zsh は `bindkey -e` を明示。`EDITOR=nvim` から vi 風にならないように。
  PowerShell は `-EditMode Emacs`）。↑↓ はどちらも打ちかけの文字を含む履歴の探索（zsh は history-substring-search を割り当て、
  PowerShell は同じ動きを自前で）。PowerShell の予測は zsh-autosuggestions と同じ薄い 1 つ（InlineView）にし、履歴を
  ほかの PowerShell と共有する（プロンプトのたびに、ほかが足したコマンドを読み込む。zsh の share_history と同じ）
- Nerd Font が無いとき（職場で `font` の許可が無く、端末が Cascadia Mono）の設定を足した: 目印 `~/.config/dotfiles/no-nerd-font`
  を `linux/core/install.sh`・`windows/setup-*.ps1` が許可に合わせて置く・消す。eza は入れない（職場の一覧から外し、`font` の
  許可しだいに）。starship は `starship.toml` の `# nerd-font:` の値と starship の no-nerd-font の設定を合わせた
  `starship-plain.toml` を使う（`.zshrc`・`windows/profile.ps1` が starship.toml の変更で作り直す）。LazyVim は
  `lua/plugins/no-nerd-font.lua` で mini.icons を ascii にし、診断・git・補完・ステータス行・バッファの列・which-key・
  snacks・lazy.nvim の画面のアイコンを文字に替える
- `windows/profile.ps1` を zsh に合わせた: `ls`・`ll` を eza に（画面に出すときだけ。パイプの途中・スクリプト・リダイレクトでは
  Get-ChildItem のまま）、↑↓ で打ちかけの文字で始まる履歴を探す（zsh の history-substring-search の代わり）、履歴 10000 件、
  Esc 2 回で `sudo`（Windows の sudo があるとき）、`extract`（Windows 標準の tar）、`clipcopy`・`clippaste`。新しいソフトは要らない
- 職場で Neovim の設定（LazyVim）を置くのは `nvim` と `lazyvim` の両方の許可があるときだけにした（Windows の `links`・`nvim`・
  update の `nvim`、Linux の `link`・update の `nvim`）。前は Neovim が入っていれば設定を置き、開くとプラグインを落としていた
- Windows の `Invoke-Cooldown`: nvim の UTF-8 の出力が化けていた（「そのまま」が `縺昴・縺ｾ縺ｾ`）のを直した

## 2026-12-08

- ワンボタンで全部コミットする `scripts/commit-plan.ps1`: Claude が `.git/commit-plan.json` に作業ごとのコミット（メッセージと
  パス）を書き、これが順にコミットして予定を消す（`-Push` で push も、`-DryRun` で確かめるだけ）。HEAD が予定と違う・先に
  git add 済み・変更の無いパスがあるときは何もせずに止まる（古いコミットのコマンドをもう一度実行して、別の変更が違う
  メッセージで入った事故を防ぐ）。CLAUDE.md のコミットのルールもこれに変えた
- 12-04 の変更（WezTerm の Ubuntu 対応・install-terminal.sh・リモートデスクトップ）が 12-02 のメッセージでコミットされていたので、
  push 前に取り消して正しいメッセージでコミットし直した
- `docs/usage.md`・README: `keys` と `MIGRATE_FROM` の説明が前の作り（ディストロの鍵を移す）のままだったのを直した

## 2026-12-04

- 新しい入口 `linux/install-terminal.sh`: 端末エミュレーターの設定だけ（ステップ `fonts wezterm`）を入れる。AI ラボの設定
  （別のリポジトリ）から、端末だけこの dotfiles にそろえるため。README・`docs/usage.md` に書いた
- `wezterm`（`linux/core/install.sh`・`linux/lib.sh`）: ネイティブの Ubuntu に対応。作者の apt リポジトリ（apt.fury.io/wez）の
  wezterm-nightly のうち、版の頭のビルド日が 7 日以上前のものを入れる（無ければ同じリポジトリの安定版）。未検証
  （リポジトリに古い nightly が残っているか、版の形式が `YYYYMMDD-...` か）
- WezTerm `config/appearance.lua`: 環境変数 `WEZTERM_REMOTE_DESKTOP=1` のとき（GPU の無い xrdp のセッションなど）は
  `front_end = 'Software'`、点滅なし、fps を下げる（描き直しが減り、リモートで送る画面も減る）

## 2026-12-02

- winget（自宅・職場）に Tera Term・サクラエディタ・DuckDB CLI・LogExpert を足した（職場は許可 `teraterm`・`sakura`・
  `duckdb`・`logexpert`。`allow.json`）。職場の Ubuntu の基本に ripgrep を足した（Windows の winget と同じ。自宅の Linux は
  前から入っている）。`docs/windows.md`・`docs/work-fallbacks.md` も直した。klogg は Ubuntu 24.04・Fedora 向けの公式の
  パッケージが無いので入れない
- `windows/lib/zed.ps1`: Zed が入っていないと StrictMode で `$null.Source` が失敗していた（`zed で失敗`）のを直した

- `keys`（`linux/core/install.sh`）: 鍵の名前をスクリプトに書かない（`SSH_KEYS` を外した）。Windows の `~/.ssh` にある秘密鍵
  （1 行目が `BEGIN ... PRIVATE KEY`。`.ppk` は見ない）を全部 Windows の ssh-agent に登録する。ディストロの `~/.ssh` からは移さない。
  keychain（`.config/zsh/ssh-agent.zsh`・`.zshrc.local`）も `~/.ssh/*.pub` と対の鍵を全部読む。`docs/usage.md` も直した

- 新しい計画 `docs/cheatsheet-plan.md`（Windows・Fedora・各ソフト・OS を横断するので Fedora の計画から分けた。README・CLAUDE.md から参照）:
  「キーの一元管理とチートシートの透かし」（K1〜K5。COSMIC・Windows・PowerToys の既定のキーも載せ、実際の設定を読んでシートを変える）を足した。今あるもの（WezTerm の
  Leader → `?`、LazyVim の which-key）と、ばらばらに定義している場所を表にした
- Ubuntu 24.04 の WSL（試験用のディストロ）で `install-work.sh` を許可なしと `nvim,lazyvim,claude` で通した（どちらも終了コード 0。
  2 回目も同じ結果）
- `linux/lib.sh` の apt: 推奨（Recommends）を入れない（`--no-install-recommends`）。python3-pynvim が apt の古い neovim 0.9 を
  `/usr/bin/nvim` に入れていた。`linux/core/install.sh` の lazyvim は、自動で入った apt の neovim を外す

## 2026-12-01（5）

- Zed のキー `.config/zed/keymap.json`: pridees/zed-vim-keymapping（MIT、commit 2ae574c、2026-11-13）の LazyVim に
  近いキーから AI のキーを外し、LazyVim に足したキー（Alt+h/j/k/l の大きさ、挿入・ビジュアルの Alt+j/k）を入れた。
  `windows/lib/zed.ps1` が `%APPDATA%\Zed\keymap.json` に置く（前のものは退避）
- 職場の AI は会社が決めたもの（Microsoft 365 Copilot・Cowork・Claude Code on Bedrock）、それ以外は届け出。
  職場の Claude Code は `~/.claude/settings.json` の env で Bedrock を使い、余計な通信と自動更新を切る（`linux/core/install.sh`
  の `claude_bedrock`）。`allow.json` の claude・codex の説明も直した
- Windows Terminal を WezTerm に近づけた（自宅・職場とも）: 余白・四角のカーソル・スクロールバー・閉じるときに確かめない。
  Leader の代わりに Alt+Shift+＜Leader の後のキー＞（x c n b r , . l [ /）。WezTerm にも同じキーを足した

## 2026-12-01（4）

- **入口を自宅用と職場用で分けた**（取り違えの事故を防ぐ）: Windows は `windows/setup-home.ps1` / `setup-work.ps1`・
  `update-home.ps1` / `update-work.ps1`、本体は `windows/lib/setup-core.ps1` / `update-core.ps1`（旧 `setup.ps1` / `update.ps1`。
  直接は実行できない）。Linux は `linux/install-home.sh` / `install-work.sh`・`update-home.sh` / `update-work.sh`、本体は
  `linux/core/`（旧 `linux/install.sh` / `update.sh`）。`-Work` / `-Personal` と `DOTFILES_PROFILE` は廃止。入口と
  `profile.json` が食い違ったら止まる。`-With`・`-Bump` は自宅だけ、`-Allow`・`-NoWizard` は職場だけ
- アプリの一覧もファイルを分けた: `windows/packages-home.psd1` / `packages-work.psd1`（旧 `packages.psd1`）、
  `linux/packages-home.sh` / `packages-work.sh`。職場の入口は自宅の一覧を読まない。職場の Linux は Ubuntu だけ
- 職場の Neovim は `nvim`（本体）と `lazyvim`（LazyVim とプラグイン）の両方の許可が要る（片方でも無ければ入れない）。
  devc は `nvim`・`lazyvim`・`rancher` の全部。psd1 の Allow に配列を書くと全部の許可が要る
- 職場の次の候補として Zed（許可 `zed`）。`.config/zed/settings.json` と `windows/lib/zed.ps1`（ステップ `zed`）で AI・
  自動更新・利用状況の送信を切る。Zoom（許可 `zoom`）、HackGen（`font`）、Microsoft.WinGet.Client（`winget-client`）も許可制に
- 職場の PowerToys は AI を使う「高度な貼り付け」を止める（シャドー AI・BYOAI にしない）
- `linux/lib.sh`: profile.json が無いときは入口（`DOTFILES_ENTRY`）で判断する（職場の入口を自宅＝全部許可と扱わない）
- CLAUDE.md・README・docs: 新しい入口の名前と、職場の機密を書かない・許可の答えはローカルだけ・シャドー IT/AI/BYOAI の決まり
- `windows/setup.ps1`（今の setup-home.ps1）をこの PC で実行して見つけた問題を直した:
  - `$PROFILE` に書く 1 行の行末コメントが閉じ括弧 `}` まで消し、プロファイルが読まれなかった。コメントを外し、
    前に setup.ps1 が書いた古い中身は退避せずに書き直すようにした
  - 実行ポリシー: Process スコープが優先されて `Set-ExecutionPolicy` が例外になる → 結果（CurrentUser が RemoteSigned か）で判断
  - kanata の `--check` の結果を、GUI 版でも終了コードが取れるように `Start-Process -Wait` で見る
  - 入れたばかりの nvim などが見つかるように、始めに PATH を読み直す（`update.ps1` も）
- `windows/lib/winget.ps1`: `winget install` を別のプロセスで動かして待つ（直接呼ぶと、出力をパイプしているときに
  呼んだ側の PowerShell ごと終わることがあった）。ログは一時フォルダに置き、最後の数行だけ出す
- `windows/profile.ps1`: PSReadLine の予測の表示は、出力をリダイレクトしていないときだけ有効にする（`pwsh -Command` で例外になった）
- WezTerm（Windows）を winget（`wez.wezterm.nightly`）で入れるのをやめ、GitHub の nightly の zip を sha256 を確かめて
  `%LOCALAPPDATA%\Programs\WezTerm` に入れる `windows/lib/wezterm.ps1` を追加（winget の manifest はどの版も同じ URL を指し、
  nightly が差し替わるとハッシュが合わず入らない）。更新は、初めて見たビルドを取っておいて 7 日後に入れる（`update.ps1` の wezterm）
- `windows/lib/winget.ps1`: ほかのインストールが動いている（0x8A150102）ときは 60 秒待って 3 回までやり直す。
  1 つの導入が 20 分で終わらなければ打ち切って次へ（サンドボックスで Microsoft.365Copilot が止まった）
- `windows/lib/common.ps1`: JSON の日時を読む `ConvertTo-UtcDate`（ConvertFrom-Json が DateTime にした値を、日本語の
  カルチャの `[datetime]::Parse` で読み違えないように）。winget の 7 日待ちもこれで読む
- 職場版を最低限に: winget は端末・シェル・エディタのセットだけ（7-Zip・Everything は自宅だけの `tools` に）、
  GitHub CLI（`github`）・Rancher Desktop（`rancher`）・win32yank（`nvim`）は許可制。Ubuntu の apt も最低限にし、
  LazyVim に要るものは `nvim`、lazygit は `lazygit`、Claude Code・Codex は `claude`・`codex`、devc は `nvim` と `rancher` の
  両方の許可があるときだけ。Docker Engine は職場では入れない（Rancher Desktop の WSL 統合）
- winget の一覧から Microsoft 365 と Microsoft のアプリ（Edge・Teams・Outlook・OneDrive・Copilot・Windows App）を外した（会社が管理）
- WinSCP と WinSSH-Pageant（NathanBeals.WinSSH-Pageant）を自宅・職場の両方に追加。`windows/lib/ssh.ps1` と setup.ps1 の
  `ssh` ステップが、サインイン時の起動と Windows の ssh-agent サービスを確かめる（WinSCP が Windows の ssh-agent の鍵を使える）
- 許可の表 `allow.json` と、職場で実行したときに 1 つずつ聞くウィザード（`setup.ps1` の profile、`linux/install.sh` の初め。
  `-NoWizard` / `DOTFILES_NO_WIZARD=1` で聞かない）
- `linux/lib.sh`: WSL で Linux 側に profile.json が無ければ Windows 側のものを読む（これまで Ubuntu は常に自宅扱いだった）。
  jq が無くても読める
- `windows/sandbox/`: setup.ps1 を Windows サンドボックス（まっさらな Windows）で通しで試す `run.ps1`。setup.ps1 は
  環境変数 `DOTFILES_LOG` があれば出力をそこにも書く。`-Allow` が `System.Object[]` という文字列で渡っていたのを直した

## 2026-12-01（3）

- `windows/` を追加: `setup.ps1`（Windows PowerShell 5.1 から始めて PowerShell 7 で続ける。winget のアプリ・HackGen・
  リンク・`$PROFILE`・Windows Terminal・スタートメニュー・PowerToys・CapsLock・WezTerm・LazyVim）と `update.ps1`
- `windows/packages.psd1`: winget のアプリ（VS Code とランタイム類は除く。クリエイティブ・ゲーム・NZXT・Yamaha は `-With`）
- `windows/profile.ps1`: 今の PowerShell のプロファイルを移した（JetBrainsMono をやめ HackGen、starship は dotfiles の設定、
  依存の自動導入は setup.ps1 へ、端末との連携 OSC 7 / OSC 9;9 / OSC 133 / DOTFILES_CMD を追加）
- `windows/terminal/dotfiles.json`: Windows Terminal に足す設定（既定 PowerShell 7、Catppuccin Mocha、WezTerm とそろえたキー、
  前のタブを戻す、Rancher などのプロファイルを隠す、WSL は Linux のホームで開く）
- 職場用: `~/.config/dotfiles/profile.json`（`-Work -Allow ...`）で PowerToys・kanata・WezTerm などを許可されたものだけに。
  通らなかったときの代わりを `docs/work-fallbacks.md` と `windows/vscode/keybindings.json` に
- `.config/wezterm/` を追加: KevinSilvester/wezterm-config を土台に、sravioli の harbor・chord・mosaic・lantern、
  Neovim とのペイン移動（`glue/nav.lua`）、WSL・SSH のドメイン、起動メニュー、PowerToys Awake、Windows のシステム情報、
  通知、エクスプローラーで開く。Leader は Ctrl+Space
- `.config/nvim`: smart-splits.nvim（v2.1.1-final に固定。端に着いたらユーザー変数で WezTerm に頼む）、IS_NVIM を立てる
  `config/wezterm.lua`、lazy の更新の確認を止め lazy.nvim 自体も `lazy-lock.json` の版で、Mason のレジストリを固定
- `.config/nvim/lazy-lock.json` をコミット（push から 7 日経った commit）
- `.zsh_plugins.txt`: プラグインを `preset:… pin:…` で 7 日前の commit に固定（`kind:defer` が使う zsh-defer も）
- `.config/zsh/wezterm.zsh` を追加: OSC 7・OSC 133（WezTerm と Windows Terminal）、終わったコマンドを WezTerm に知らせる
- 7 日待ち（サプライチェーン対策）: `scripts/cooldown.lua`（ロックとピンを GitHub の push・公開の時刻で 7 日前の版に）、
  `pins/releases.json`（GitHub のリリースの版と sha256）、`.config/wezterm/plugins-lock.json`、winget は初めて見てから 7 日、
  npm は `--before` と `min-release-age`。説明は `docs/cooldown.md`
- `linux/install.sh`・`linux/update.sh`・`linux/lib.sh` を追加: `fedora/install.sh` を移して Ubuntu（apt）にも対応。
  Neovim（Ubuntu）・starship・lazygit・wsl2-ssh-agent・HackGen・antidote はピンの版を sha256 を確かめて入れる。
  `Lazy! sync` をやめ `Lazy! restore`。lazygit の COPR と starship のインストーラをやめた
- `linux/install.sh` に `wezterm`（COPR の nightly をビルドから 7 日）・`kanata`・`cosmic`（Super+T を WezTerm）を追加。
  `native` は COSMIC でも fcitx5 にし、切り替えを Alt+` に
- `fedora/install.sh` は `linux/install.sh` を呼ぶだけに
- `.config/kanata/kanata.kbd` を追加: CapsLock を単独で Esc / 押したままで Ctrl（Windows と Linux で同じ）
- `.config/starship.toml`: `custom.weather` は Linux だけ、`custom.winget` は Windows だけで pwsh に
- `.gitattributes` を追加（改行は LF、`.cmd` `.bat` は CRLF）
- `CLAUDE.md`: セットアップの場所（`linux/`・`windows/`）、7 日待ちの決まり、構文チェックに `linux/*.sh` と `windows/*.ps1` を足した
- `docs/keybindings.md`・`docs/windows.md`・`docs/work-fallbacks.md`・`docs/cooldown.md` を追加、README・`docs/usage.md`
  （Ubuntu の 1b、COSMIC）・計画（手順 B を COSMIC に、決めたこと、未検証）を更新

## 2026-12-01（2）

- 前の変更の誤りを直した: 「VS Code 同梱の ripgrep を使う」は逆だった。Todo Tree などの拡張機能は VS Code 同梱の
  rg（`vscode-ripgrep`）を見つけられないので、VS Code の外で入れた rg を指す必要がある
- `fedora/install.sh` `devc`: WSL の VS Code サーバーのマシン設定に `todo-tree.ripgrep.ripgrep: /usr/bin/rg` を入れる
  （Windows のユーザー設定の `rg.exe` より優先）
- ワークスペースの ODM-Poser・astraxgo: `devcontainer.json` の `/usr/bin/rg` の指定を戻し、理由をコメントに書いた
- `docs/usage.md`・計画の ripgrep の説明を直した

## 2026-12-01

- WSL で鍵が見えない（`ssh-add -l` が `communication with agent failed`）のを修正: Windows PowerShell 5.1 は
  `-Command -` で標準入力から読む 26 文字以上の行を壊し、wsl2-ssh-agent の PowerShell 側が構文エラーで動いて
  いなかった。`.local/bin/wsl2-ssh-agent-pwsh`（PowerShell 7 を `-NoProfile` で）を `--powershell-path` に渡す
- `fedora/install.sh` `wsl`: unit を取ってきて書き換えるのをやめ、自分で書く。ソケットは
  `$XDG_RUNTIME_DIR/wsl2-ssh-agent/agent.sock`（`.zshenv` も）。`Restart=always`（諦めると終了コード 0 で
  終わり、`on-failure` では戻らなかった）。鍵が無いのか繋がらないのかを分けて表示
- `fedora/install.sh` `windows`: PowerShell 7 を winget で入れる
- `fedora/install.sh` `docker`: WSL で `~/.docker/config.json` が無ければ置く（Windows の Rancher Desktop の
  `docker-credential-secretservice` を docker が自動で使い、イメージの取得が失敗していた）
- `.local/bin/devc` とステップ `devc` を追加: 公式の devcontainer CLI で開発コンテナを作り、中で LazyVim を開く。
  VS Code と同じ `devcontainer.json`・同じコンテナを使う。ホストの ssh-agent のフォルダをマウントする
- `.config/nvim`: コンテナの中ではクリップボードを OSC 52 に
- `.config/zsh/ssh-agent.zsh`: rc から起動するときも PowerShell 7 で
- ワークスペースの ODM-Poser・astraxgo（別リポジトリ）: `devcontainer.json` の `/usr/bin/rg` の指定を外し、
  VS Code 同梱の ripgrep を使うように
- `docs/usage.md` に「5. 開発コンテナを LazyVim で使う（devc）」と困ったときの項目、計画と README を更新

## 2026-11-29（3）

- `fedora/install.sh`: 鍵を Windows の ssh-agent に入れる所を `migrate` から新しいステップ `keys` に分けた。
  読む場所は `MIGRATE_FROM` のディストロ、無ければこのディストロの `~/.ssh`。登録済みの鍵は飛ばす
- `fedora/install.sh`: パッケージを入れる `pkg` が dnf の無い環境では pacman を使うようにした。
  移行前の Arch でも `SKIP_OS_CHECK=1 install.sh link windows keys wsl` で wsl2-ssh-agent に切り替えられる
- `docs/usage.md` に「0. （移行前）Arch で wsl2-ssh-agent に切り替える」、計画に A1b、引き継ぎ資料を更新

## 2026-11-29（2）

- `fedora/install.sh` にステップ `ai` を追加: Claude Code（公式インストーラ）と Codex（npm、置き場所は `~/.local`）
- 切り替えコマンド `.local/bin/ai` を追加（`ai use claude|codex`、`ai status`、`ai update`、`AI_CLI=` で一時上書き）
- 端末フォントを HackGen Console NF に変更（ネイティブは `/usr/local/share/fonts`、WSL は Windows にユーザー単位で登録）。
  JetBrainsMono Nerd Font はやめた
- `migrate` で `~/.codex` と `~/.config/ai` も移すようにした
- Docker の Fedora コンテナの中を WSL と誤判定しないようにした（`/.dockerenv` を見る）
- セットアップ手順 `docs/usage.md` と、Arch 側への引き継ぎ `worklog/2026-11-29-handoff-to-arch.md` を追加
- `CLAUDE.md`: 最後に push のコマンドも示すルールにした

## 2026-11-29

- Fedora のセットアップスクリプトを追加: `fedora/install.sh`（WSL とネイティブ。ディストロは入れてある前提。
  日本語化、zsh、LazyVim、Docker、wsl2-ssh-agent、RPM Fusion、Mozc と SKK、デュアルブートの時計。
  WSL では interop で Windows 側の ssh-agent サービス・Nerd Font・win32yank も入れ、`MIGRATE_FROM=` で
  旧ディストロの設定と SSH 鍵（Windows の ssh-agent へ）を移す）
- USB SSD 用のポータブル化スクリプトを追加: `fedora/portable-usb.sh`（ディスク操作はせず、結果を確かめる）
- LazyVim の設定を追加: `.config/nvim`（Catppuccin Mocha）
- `.zshrc`: ホスト専用の設定（keychain、`BROWSER`）を `.config/zsh/ssh-agent.zsh` と `.config/zsh/wsl.zsh` へ
  分け、ツールはあるときだけ使うようにした。EDITOR は nvim があれば nvim。`eza --icons=auto`。
  `~/.zshrc.local` があれば読む
- `.zshenv` を追加: WSL で wsl2-ssh-agent のソケットを `SSH_AUTH_SOCK` にする
- `.local/bin/dnf_check_updates.sh` を追加
- 計画書 `docs/fedora-plan.md`、`CLAUDE.md`、`README.md`、この `CHANGELOG.md` を追加
