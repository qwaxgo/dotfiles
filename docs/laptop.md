# ノート PC（自宅のほかの Windows）をデスクトップと同じ設定にする

デスクトップと同じ winget のアプリ（`windows/packages-home.psd1`）と、端末・PowerShell・Neovim・キー配置の設定を、
スクリプト 1 本（`windows/bootstrap-home.ps1`）で入れる。何もない Windows でも、前に setup した PC でも同じ手順。
入らないもの: Steam のゲーム（winget に無い）、`games` と `hardware` のグループ（このデスクトップの機器・遊び用）、
Microsoft 365 などの Microsoft のアプリ、ランタイム類（アプリが要るときに入る）。
機器が要るアプリ（`packages-home.psd1` の `Requires`。NVIDIA の PhysX、NZXT CAM）は、その機器がある PC にだけ入る。

## 0. 出かける前（デスクトップで）

- dotfiles の変更を GitHub に push しておく（ノート PC は GitHub から取る）:
  `pwsh -File scripts\commit-plan.ps1 -Push`（予定が無ければ `git push`）
- 遠隔操作の準備はできている（2026-12-11 に確かめた）: Tailscale にサインイン済み・無人でも動く（Unattended）、
  リモート デスクトップが有効（NLA あり）、AC 電源ではスリープしない。電源は切らない（再起動は大丈夫: Tailscale は
  サインインの前から動く）

## 1. ノート PC でスクリプトを実行する

Windows PowerShell（スタートで「PowerShell」）を開いて、まだ clone していなければ:

```powershell
irm https://raw.githubusercontent.com/qwaxgo/dotfiles/master/windows/bootstrap-home.ps1 -OutFile $env:TEMP\bootstrap-home.ps1
powershell -ExecutionPolicy Bypass -File $env:TEMP\bootstrap-home.ps1
```

clone してあれば（`~\.dotfiles` がある）:

```powershell
powershell -ExecutionPolicy Bypass -File $HOME\.dotfiles\windows\bootstrap-home.ps1
```

やること: Git を入れる → `~\.dotfiles` を clone（あれば `git pull`）→ `setup-home.ps1 -With creative`
（PowerShell 7 → winget のアプリ → HackGen → 設定のリンク → PowerShell のプロファイル → Windows Terminal → SSH → PowerToys →
CapsLock → WezTerm → Neovim → Zed → WSL。詳しくは [windows.md](windows.md)）。

- 時間がかかる（アプリが 60 個ほど）。途中で UAC の確認が出たら「はい」。止まったように見えても待つ
  （1 つのアプリは最大 20 分で打ち切って先へ進む）
- 入らなかったアプリは最後に黄色で出る。もう一度実行すれば、入っていないものだけ入れ直す
- 遊び用も入れるなら `-With creative,games` を付ける（Steam・CurseForge など。ゲーム自体は Steam から）
- 終わったら、Windows Terminal と PowerShell を開き直す（フォントとプロファイルが変わる）

### うまくいかないとき

| 出たもの | すること |
|---|---|
| `winget が無い` | Microsoft Store で「アプリ インストーラー」を更新して、もう一度 |
| `未コミットの変更がある` | ノート PC で手で変えたファイル。中身を見て、いらなければ `git -C $HOME\.dotfiles stash` してもう一度 |
| `git pull に失敗した` | ノート PC の `~\.dotfiles` が GitHub と分かれている。`git -C $HOME\.dotfiles log --oneline -3` で中身を見る |
| 自宅 / 職場が食い違うと出て止まる | この PC の `~\.config\dotfiles\profile.json` が職場になっている。自宅の PC なら、そのファイルを消してからもう一度 |

## 2. デスクトップを遠隔操作する（Tailscale + リモート デスクトップ）

1. ノート PC の Tailscale（1 で入る）を開き、デスクトップと同じアカウントでサインインする
   （タスクバーの Tailscale のアイコン →「Log in」。ブラウザが開く）
2. デスクトップが見えるか確かめる（PowerShell で）: `tailscale status` に `qwaxgo-asrock` が出て、`tailscale ping qwaxgo-asrock` が返ればよい
3. リモート デスクトップでつなぐ: `mstsc /v:qwaxgo-asrock`（「リモート デスクトップ接続」でコンピューター名に `qwaxgo-asrock`）
4. ユーザー名はデスクトップの Microsoft アカウントのメールアドレス、パスワードは Microsoft アカウントのパスワード
   （PIN ではない）。「証明書を確認できない」は Tailscale の中なので「はい」でよい

つながらないとき:

- `tailscale status` にデスクトップが出ない・offline: デスクトップの電源が切れたかネットにつながっていない（遠くからは直せない）
- パスワードが通らない: デスクトップに PIN（Windows Hello）でしかサインインしたことがないと、リモート デスクトップが
  Microsoft アカウントのパスワードを受け付けないことがある。帰ったら、デスクトップで一度パスワードでサインインする
  （設定 → アカウント → サインイン オプションの「Microsoft アカウント用に Windows Hello サインインを必須にする」を切ると
  パスワードでサインインできる）
- リモート デスクトップでつなぐと、デスクトップの画面はロックされる（同時に 2 人は使えない。Windows 11 Pro の仕様）

## 3. ついでにできること（任意）

- WSL の Fedora（Linux 側）も同じにするなら、`docs/usage.md` の手順（`fedora/install.sh`）
- SSH の鍵はリポジトリに無い。要るなら OneDrive の `.ssh` から `~\.ssh` にコピーして、`ssh-add` で Windows の ssh-agent に登録する
