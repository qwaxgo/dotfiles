# 職場で許可が出なかったときの代わり

職場（Windows Terminal + Ubuntu の WSL）では、**開発に最低限要る端末とエディタのセットだけ**を入れる。
ほかは申請して許可が出たものだけ。通らなかったものは、Windows・Ubuntu の標準と VS Code で近いことをする。
セキュリティと開発の業務に関係ないものは一切入れない（連絡は会社の Teams なので Discord・Slack も入れない）。
Microsoft 365 と Microsoft のアプリ（Edge・Teams・Outlook・OneDrive など）は会社が管理しているので、スクリプトでは扱わない。
シャドー IT・シャドー AI・BYOAI にしない: 許可の無いものは入れず、入れたものでも AI の機能・自動更新・利用状況の送信は切る
（PowerToys の「高度な貼り付け」、Zed の AI）。職場の AI は会社が決めたもの（Microsoft 365 Copilot・Cowork・
Claude Code on Bedrock）で、それ以外（Codex・Zed の AI など）は届け出が要る。
入れるものを足すとき（winget・apt・npm）は、迷えば本人に確かめてから。

入口は自宅と別のファイル（`windows/setup-work.ps1`・`update-work.ps1`、`linux/install-work.sh`・`update-work.sh`）。
一覧も別（`windows/packages-work.psd1`、`linux/packages-work.sh`）で、職場の入口は自宅の一覧を読まない。
このリポジトリは自分の設定なので、職場の機密（会社名・社内の URL やホスト名・申請の中身）は書かない。
許可の答えは各 PC の `profile.json` だけに置き、新しくセットアップするたびにその場で確かめる。

## エディタの段階

予備のエディタは VS Code だけ。Neovim か Zed は**どちらか一方**を、許可の結果で決める。

| 通ったもの | 入るもの | キー |
|---|---|---|
| `nvim` と `lazyvim` | Neovim + LazyVim、（`vscode` も通れば）VS Code | LazyVim のまま |
| `nvim` だけ | Neovim + プラグインなしの設定（`.config/nvim/lua/vanilla/`）、VS Code。Zed は入れない | LazyVim のキーを生成したもの。代わりが無いキーは「このキーは使えません」と出る |
| `nvim` が通らず `zed` | Zed + VS Code。Neovim とその道具は入れない | Zed は `.config/zed/keymap.json`、VS Code は VSCodeVim |
| `vscode` だけ | VS Code | VSCodeVim（`vsc-vim` が通れば） |

LazyVim に無い外部のプラグイン（今は `smart-splits`）と VS Code の拡張は、1 つずつ許可が要る。
許可の無いものや要らなくなったものが入っていても、スクリプトは消さずに知らせるだけ。
キーの対応は [keys/coverage.md](../keys/coverage.md)。

## 職場で必ず入れるもの

- Windows（winget）: PowerShell 7・Windows Terminal・WSL・Git for Windows・Starship・zoxide・fzf・bat・ripgrep・fd、
  WinSCP・WinSSH-Pageant（WinSCP が Windows の ssh-agent の鍵を使う。自宅も同じ）
- Ubuntu（apt）: スクリプトに要るもの（git・curl・unzip・tar・gzip・jq）、openssh-client、zsh・bat・zoxide・ripgrep・vim、
  日本語（locales・language-pack-ja・fonts-noto-cjk・manpages-ja）。GitHub のリリースから starship・antidote・wsl2-ssh-agent
- 入れないもの: 7-Zip・Everything・Docker Engine・Docker Desktop（有償化したので、コンテナは Rancher Desktop）・
  Discord・Slack・そのほか業務に関係ないもの

## 許可（allow）

`windows/setup-work.ps1` は最初に、許可の表（[allow.json](../allow.json)）を 1 つずつ聞いて
`~/.config/dotfiles/profile.json` に書く（Enter は今のまま。聞かないときは `-NoWizard`、まとめて足すなら `-Allow a,b`）:

```json
{ "profile": "work", "allow": ["nvim", "lazyvim", "wezterm", "rancher"] }
```

Ubuntu（WSL）の `linux/install-work.sh` は、Windows 側のこのファイルを読む（Linux 側に無ければ）。Windows 側に無いときは
同じ表を聞いて Linux 側に書く（`DOTFILES_NO_WIZARD=1` で聞かない。ファイルが無く聞かないときは何も許可しない）。
WezTerm も同じファイルを読む。許可が変わったら、もう一度 `setup-work.ps1`（または `-Only profile`）を実行する。

| 申請するもの | allow の名前 | 入るもの | 通らなかったときの代わり |
|---|---|---|---|
| HackGen | `font` | HackGen Console NF（GitHub の公式リリース） | 次の `nerdfont` |
| HackGen の代わり | `nerdfont` | CaskaydiaCove Nerd Font Mono（winget のフォントの置き場 `winget-font` の `ryanoasis.CaskaydiaCove`。Nerd Fonts の作者のもの。ファイルは GitHub のリリース）。日本語は Windows 標準の BIZ UDゴシックで補う（Windows Terminal に `CaskaydiaCove Nerd Font Mono, BIZ UDGothic`）。ネイティブの Linux はディストロの Cascadia Mono の Nerd Font 版（Fedora `cascadia-mono-nf-fonts`・Arch `ttf-cascadia-mono-nerd`・Ubuntu `fonts-cascadia-code` の 2404.23 からの版）と Noto Sans Mono CJK。WSL は Windows 側のフォントを見て目印を決める | Windows 標準の Cascadia Mono と BIZ UDゴシック（setup-work.ps1 が Windows Terminal に設定）。eza はアイコンが前提なので入れない（`ls`・`ll` は標準のまま）。目印 `~/.config/dotfiles/no-nerd-font` を置き、starship（`starship-plain.toml`）と LazyVim（`lua/plugins/no-nerd-font.lua`）はアイコンを文字に替える |
| Neovim 本体 | `nvim` | Neovim・win32yank（Windows）、Neovim（Ubuntu）。`lazyvim` が無ければプラグインなしの設定（LazyVim に近いキー） | Zed（`zed`）と VS Code |
| LazyVim とプラグイン | `lazyvim` | LazyVim と `lazy-lock.json` のプラグイン、Windows では C コンパイラ（WinLibs）、Ubuntu では gcc・make・nodejs・npm・fd・fzf・python3-pynvim。`nvim` の許可も要る | プラグインなしの設定（生成したキー） |
| smart-splits.nvim | `smart-splits` | LazyVim に無い外部のプラグイン（WezTerm と Neovim の間の移動） | Neovim の中の移動（`wincmd`）だけ |
| VS Code | `vscode` | VS Code（winget）と設定・キー（`windows/lib/vscode.ps1`）。自動更新を切る。職場は送信と組み込みの AI（Copilot）も切る | Neovim か Zed、メモ帳 |
| VS Code の拡張 | `vsc-neovim` `vsc-vim` `vsc-whichkey` `vsc-claude` `vsc-chatgpt` `vsc-wsl` `vsc-containers` `vsc-todo-tree` `vsc-catppuccin` | `pins/vscode-extensions.json` の版（公開から 7 日）。`vsc-neovim` は `nvim`、`vsc-claude` は `claude`、`vsc-chatgpt` は `codex`（一緒に入る `openai.codex-audio` も同じ許可）、`vsc-containers` は `rancher` も要る。`vsc-vim` は Neovim が使えないときだけ | 入れない |
| WezTerm | `wezterm` | WezTerm（GitHub の公式リリース） | Windows Terminal（setup-work.ps1 が配色・フォント・キーをそろえる。[keybindings.md](keybindings.md)）。セッションの保存は Windows Terminal の「前のタブを戻す」（設定済み）。ワークスペースは無い |
| lazygit | `lazygit` | lazygit（Windows・Ubuntu） | VS Code のソース管理、`git` |
| PowerToys | `powertoys` | PowerToys | 下の表 |
| kanata | `kanata` | kanata | 下の「CapsLock」 |
| GitHub CLI | `github` | gh（GitHub の SaaS 申請が通ったら） | ブラウザで GitHub |
| Rancher Desktop | `rancher` | Rancher Desktop（Windows）。WSL 統合を ON にすると Ubuntu で docker が使える | VS Code の Dev Containers も使えない。Docker Hub を使うときは別に SaaS 申請 |
| Claude Code on Bedrock | `claude` | Claude Code（Ubuntu）。`~/.claude/settings.json` の env に `CLAUDE_CODE_USE_BEDROCK=1`（会社の Amazon Bedrock）・`CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`・`DISABLE_AUTOUPDATER=1` を足す。`AWS_REGION` と AWS の認証は会社の手順で `~/.zshrc.local` などに（リポジトリに書かない） | 会社の Microsoft 365 Copilot・Cowork |
| Codex CLI | `codex` | Codex CLI（Ubuntu。npm。OpenAI の SaaS。届け出が要る） | 入れない |
| Zed | `zed` | `nvim` が**通らなかったときだけ** Zed（winget）。AI（`disable_ai`・agent・編集の予測）・自動更新・利用状況の送信を切った設定（`.config/zed/settings.json`）と、LazyVim に近いキー（`.config/zed/keymap.json`。AI のキーは外した。[keybindings.md](keybindings.md)） | VS Code |
| Tera Term | `teraterm` | Tera Term（winget） | Windows Terminal の `ssh`。シリアルは無し |
| サクラエディタ | `sakura` | サクラエディタ（winget） | メモ帳、VS Code |
| DuckDB CLI | `duckdb` | DuckDB（winget） | Excel、PowerShell の `Import-Csv` |
| LogExpert | `logexpert` | LogExpert（winget） | `Get-Content -Wait`、Ubuntu の `less +F`・`rg` |
| Zoom | `zoom` | Zoom（申請や相手しだい） | 会社の Teams |
| Microsoft.WinGet.Client | `winget-client` | PowerShell のモジュール（PowerShell Gallery）。`update-work.ps1` の winget の 7 日待ちに使う | winget の更新は手で（`winget upgrade`。7 日待ちは自分で） |
| （`nvim`・`lazyvim`・`rancher` の全部） | | devcontainer CLI・devc（開発コンテナの中で LazyVim） | VS Code の Dev Containers |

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
3. **Scancode Map**（Windows の標準。管理者と再起動が要る）: `pwsh -File ~\.dotfiles\windows\setup-work.ps1 -Only capslock-admin` を
   管理者の PowerShell で。CapsLock → Ctrl だけ（単独で Esc にはならない。Esc は Ctrl+[ で代わりになる）
4. **Keychron のファームウェア**: Keychron Launcher（ブラウザ。https://launcher.keychron.com）か VIA で、
   CapsLock のキーを `Any` → `LCTL_T(KC_ESC)`（Mod-Tap: 押したままで左 Ctrl、単独で Esc）。設定はキーボードの中に
   残るので、どの PC に挿しても同じ。ソフトを入れる必要が無い。ノート PC の内蔵キーボードには効かない

Keychron と kanata（または PowerToys）を両方使ってもぶつからない: キーボードが先に Esc / Ctrl に変えて送るので、
kanata には CapsLock が来ない。内蔵キーボードの CapsLock だけを kanata が変える。

## Ubuntu（WSL）の中

WSL の中には GUI のキーの設定は無い（キーは Windows 側で変わる）。zsh・Neovim の設定は自宅と同じで、
版は 7 日待ち（`linux/install-work.sh`、`linux/update-work.sh`）。Neovim が使えないときは標準の `vim` を使う。
