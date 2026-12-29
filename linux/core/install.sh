#!/usr/bin/env bash
# Linux のセットアップの本体（直接は実行しない）。入口は linux/install-home.sh（自宅: Fedora の WSL と USB SSD の
# ネイティブ、COSMIC）と linux/install-work.sh（職場: Ubuntu LTS の WSL）。入口を分けているのは取り違えの事故を防ぐため:
# 入口ごとにパッケージの一覧（linux/packages-home.sh / packages-work.sh）を読み、profile.json と食い違ったら止まる。
# ディストロ自体は入れてある前提。自分のユーザーで実行（必要な所だけ sudo）:
#   ~/.dotfiles/linux/install-home.sh                            # このマシンに要るステップを全部
#   MIGRATE_FROM=archlinux ~/.dotfiles/linux/install-home.sh     # WSL: 旧ディストロから設定と鍵も移す
#   ~/.dotfiles/linux/install-home.sh zsh link                   # 指定したステップだけ
# ステップ（この順に実行）:
#   base locale fonts zsh link lazyvim ai docker devc windows migrate keys wsl native wezterm kanata cosmic
#   WSL では fonts・native・wezterm・kanata・cosmic を、ネイティブでは windows・migrate・keys・wsl を飛ばす。
#   windows・migrate・keys は WSL から Windows のコマンドを呼ぶ（interop）。どのステップも何度実行してもよい。
# サプライチェーン対策: GitHub から落とすもの（Neovim・starship・lazygit・kanata・HackGen・wsl2-ssh-agent・
#   antidote）は pins/releases.json の版（公開から 7 日経ったもの）を sha256 を確かめて入れる。プラグインは
#   ロックファイルの版、npm は --before で 7 日前まで。更新は linux/update-home.sh / update-work.sh
# ディスクの分割・フォーマット・マウントはしない（ネイティブの USB SSD 化は fedora/portable-usb.sh）。
# 計画と判断の理由: docs/fedora-plan.md
set -euo pipefail
# shellcheck source=linux/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
require_entry install

BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
ALL_STEPS=(base locale fonts zsh link lazyvim ai docker devc windows migrate keys wsl native wezterm kanata cosmic)
# migrate: 旧ディストロの ~ から持ってくるもの（秘密鍵は Windows の ssh-agent へ。~/.gitconfig は
# 使わない（git の設定は ~/.config/git）。~/.zshrc.local は Arch の keychain 用なので持ってこない）
# .codex: Codex のログインと設定。.config/ai: ai コマンドの既定
MIGRATE_ITEMS=".claude .codex .config/ai .config/gh .config/git .ssh/config .ssh/known_hosts .zsh_history"
# ~ に張るリンク（.local/bin/* は step_link で足す）。~/.zshrc.local はマシンごとなので張らない
LINKS=(.zshrc .zshenv .zsh_plugins.txt .config/starship.toml .config/zsh .config/nvim)
# ネイティブだけ（WSL の端末は Windows 側の WezTerm / Windows Terminal）
NATIVE_LINKS=(.config/wezterm .config/kanata)

# ---------------------------------------------------------------------------
# Ubuntu は fd・bat の名前が違う（fdfind・batcat）。LazyVim と習慣のために別名を ~/.local/bin に
ubuntu_aliases() {
  [[ $OS == ubuntu ]] || return 0
  mkdir -p "$HOME/.local/bin"
  have fd || { have fdfind && ln -sfn "$(command -v fdfind)" "$HOME/.local/bin/fd"; }
  have bat || { have batcat && ln -sfn "$(command -v batcat)" "$HOME/.local/bin/bat"; }
  return 0
}

step_base() {
  log "base: 更新と共通パッケージ（$OS）"
  case $OS in
    fedora)
      sudo dnf upgrade -y --refresh
      pkg_from BASE
      ;;
    ubuntu)
      sudo apt-get update -qq && APT_UPDATED=1
      sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq
      # 一覧は入口ごと（職場は packages-work.sh: スクリプトに要るもの・シェル・vim の最低限だけ）
      pkg_from BASE
      ubuntu_aliases
      ;;
    arch) pkg_from BASE ;;
    *) die "知らないディストリビューション" ;;
  esac
  npmrc_cooldown
}

# ---------------------------------------------------------------------------
step_locale() {
  log "locale: 日本語化（フォント・メッセージ・タイムゾーン）。ホームのフォルダ名は英語のまま"
  case $OS in
    fedora)
      pkg_from LOCALE
      ;;
    ubuntu)
      pkg_from LOCALE
      sudo locale-gen ja_JP.UTF-8 en_US.UTF-8 >/dev/null
      ;;
  esac
  if has_systemd && have localectl; then
    sudo localectl set-locale LANG=ja_JP.UTF-8
  elif [[ $OS == ubuntu ]]; then
    sudo update-locale LANG=ja_JP.UTF-8
  else
    echo 'LANG="ja_JP.UTF-8"' | sudo tee /etc/locale.conf >/dev/null
  fi
  # WSL のタイムゾーンは Windows に合わせて WSL が設定する
  if ! is_wsl && has_systemd; then sudo timedatectl set-timezone Asia/Tokyo; fi

  # ホームのフォルダ（Desktop, Downloads, ...）を英語のままにする:
  # 英語名で作り直し、user-dirs.locale を今のロケールにして「名前を変えますか」を出さない
  mkdir -p "$HOME/.config"
  if have xdg-user-dirs-update; then LC_ALL=C xdg-user-dirs-update --force; fi
  echo ja_JP > "$HOME/.config/user-dirs.locale"
  note "シェルの出力は英語のまま（.zshrc の LANG=en_US.UTF-8）。GUI とシステムは日本語"
}

# ---------------------------------------------------------------------------
# 端末のフォント: HackGen Console NF（日本語が全角幅にそろう等幅 + Nerd Fonts のアイコン）
FONT_NAME="HackGen Console NF"

# pins/releases.json の HackGen の NF 版 zip を確かめて展開し、HackGen Console NF の .ttf を $1 に置く
# （同じ zip の HackGen35 は字幅が 3:5 の別ファミリーなので除く）
fetch_hackgen() {
  local out=$1 tmp zip
  { have jq && have unzip; } || pkg jq unzip
  tmp=$(mktemp -d)
  zip=$(pin_fetch hackgen nf "$tmp")
  unzip -q "$zip" -d "$tmp/x"
  mkdir -p "$out"
  find "$tmp/x" -name 'HackGenConsoleNF-*.ttf' -exec cp {} "$out/" \;
  rm -rf "$tmp"
  compgen -G "$out/HackGenConsoleNF-*.ttf" >/dev/null || die "zip に HackGenConsoleNF-*.ttf が無い"
}

# HackGen の代わり（許可 nerdfont）のファミリー: Fedora・Ubuntu は Microsoft の Cascadia Mono NF、Arch は Nerd Fonts の
# CaskaydiaMono、Windows は Nerd Fonts の CaskaydiaCove（winget-font）
ALT_FONT_RE='Cascadia Mono NF|CaskaydiaMono Nerd Font|CaskaydiaCove Nerd Font'
NO_NERD_FONT_MARKER=$HOME/.config/dotfiles/no-nerd-font

# 端末のフォントに Nerd Font（HackGen か代わり）があるか。WSL は端末が Windows 側なので、Windows のフォントのフォルダを見る
have_nerd_font() {
  if is_wsl; then
    local wh d
    wh=$(win_home) || return 1
    for d in "$wh/AppData/Local/Microsoft/Windows/Fonts" /mnt/c/Windows/Fonts; do
      compgen -G "$d/HackGenConsoleNF-*.ttf" >/dev/null && return 0
      compgen -G "$d/CaskaydiaCoveNerdFontMono-*.ttf" >/dev/null && return 0
    done
    return 1
  fi
  have fc-list && fc-list : family | grep -qE "$FONT_NAME|$ALT_FONT_RE"
}

install_hackgen() {
  log "fonts: $FONT_NAME（端末・LazyVim。eza・starship のアイコン入り）"
  if fc-list | grep -q "$FONT_NAME" && [[ -z ${FORCE:-} ]]; then
    note "入っている"
    [[ -n $(installed_pin hackgen) ]] || set_installed_pin hackgen "$(pin hackgen tag)"
    return
  fi
  local tmp
  tmp=$(mktemp -d)
  fetch_hackgen "$tmp"
  sudo mkdir -p /usr/local/share/fonts/HackGenConsoleNF
  sudo cp "$tmp"/*.ttf /usr/local/share/fonts/HackGenConsoleNF/
  rm -rf "$tmp"
  sudo fc-cache -f
  set_installed_pin hackgen "$(pin hackgen tag)"
}

# 端末のフォントは 3 段（windows/lib/setup-core.ps1 の Step-Fonts と同じ）: HackGen（許可 font）→
# Cascadia Mono の Nerd Font 版 + Noto Sans Mono CJK（許可 nerdfont。ディストロのパッケージ）→ 無し（アイコンなし）。
# 最後に、Nerd Font が実際にあるかで目印を置く・消す（.zshrc・windows/profile.ps1・LazyVim は目印があるとアイコンを使わない）
step_fonts() {
  if is_wsl; then
    note "fonts: WSL では入れない（端末は Windows 側なので、フォントも Windows 側: windows/setup-*.ps1）。Windows のフォントを見て目印を決める"
  elif allowed font; then
    install_hackgen
  elif allowed nerdfont; then
    log "fonts: Cascadia Mono の Nerd Font 版（font の許可が無いので代わり。日本語は Noto Sans Mono CJK）"
    pkg_from NERDFONT
    have fc-list && fc-list : family | grep -qE "$ALT_FONT_RE" ||
      warn "Cascadia Mono の Nerd Font 版が無い（このディストロの版には入っていない）: アイコンなしにする"
  else
    note "fonts: 飛ばす（職場で font も nerdfont も許可が無い。eza は入れず、シェルと LazyVim はアイコンなし）"
  fi
  if have_nerd_font; then
    rm -f "$NO_NERD_FONT_MARKER"
  else
    mkdir -p "${NO_NERD_FONT_MARKER%/*}"
    [[ -e $NO_NERD_FONT_MARKER ]] || echo "Nerd Font が無い（linux/core/install.sh の step_fonts）" > "$NO_NERD_FONT_MARKER"
    note "Nerd Font が無いので、シェルと LazyVim はアイコンなし（目印 $NO_NERD_FONT_MARKER）"
    is_wsl && note "Windows 側でフォントを入れたら、もう一度: install-*.sh fonts"
  fi
}

# ---------------------------------------------------------------------------
step_zsh() {
  log "zsh: antidote・starship・ログインシェル"
  pkg_from ZSH
  install_antidote
  # starship: ディストロのパッケージは無いか古いので、ピンのリリース（~/.local/bin）
  install_starship
  # eza はアイコンが Nerd Font 前提なので、職場では font か nerdfont の許可があるときだけ（Windows の一覧の 'font|nerdfont' と同じ）。
  # アイコンを出すかは step_fonts の目印で決まる
  if nerd_font_allowed; then
    have eza || pkg eza
    have eza || warn "eza が入らなかった: ls は素の ls のまま（.zshrc は eza が無ければ alias しない）"
  else
    note "eza: 飛ばす（職場で font も nerdfont も許可が無い。ls は素の ls）"
  fi
  local zsh_path
  zsh_path=$(command -v zsh)
  if [[ $(getent passwd "$USER" | cut -d: -f7) != "$zsh_path" ]]; then
    sudo usermod -s "$zsh_path" "$USER"
    note "ログインシェルを zsh にした（次のログインから）"
  fi
}

# ---------------------------------------------------------------------------
# $1: ~ からの相対パス。既にあるものは $BACKUP_DIR へ退避してからリンク
link_one() {
  local rel=$1 src="$DOTFILES_DIR/$1" dst="$HOME/$1"
  [[ -e $src ]] || { warn "dotfiles に無い: $rel"; return 0; }
  if [[ -L $dst && $(readlink "$dst") == "$src" ]]; then return 0; fi
  if [[ -e $dst || -L $dst ]]; then
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    mv "$dst" "$BACKUP_DIR/$rel"
    note "退避: ~/$rel -> $BACKUP_DIR/$rel"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  note "リンク: ~/$rel"
}

step_link() {
  log "link: dotfiles ($DOTFILES_DIR) を ~ にリンク"
  local rel f
  for rel in "${LINKS[@]}"; do
    # Neovim の設定は nvim の許可があるときだけ（lazyvim の許可が無ければ、設定の中でプラグインなしになる）
    if [[ $rel == .config/nvim ]] && ! nvim_allowed; then note "nvim の設定: 飛ばす（職場で nvim の許可が無い）"; continue; fi
    link_one "$rel"
  done
  if ! is_wsl; then for rel in "${NATIVE_LINKS[@]}"; do link_one "$rel"; done; fi
  for f in "$DOTFILES_DIR"/.local/bin/*; do link_one ".local/bin/$(basename "$f")"; done
}

# ---------------------------------------------------------------------------
step_lazyvim() {
  set_marker vanilla-nvim "$(allowed lazyvim && echo 0 || echo 1)"
  set_marker no-smart-splits "$(allowed smart-splits && echo 0 || echo 1)"
  nvim_allowed || { note "lazyvim: 飛ばす（職場で nvim の許可が無い。代わり: VS Code、Zed（Windows）、vim）"; return 0; }
  if ! lazyvim_allowed; then
    log "nvim: Neovim とプラグインなしの設定"
    pkg git curl ripgrep
    if [[ $OS != fedora ]] || ! have nvim; then install_nvim; fi
    link_one .config/nvim
    if allowed smart-splits; then install_smart_splits_pack; fi
    return 0
  fi
  log "lazyvim: Neovim と LazyVim が使うもの"
  case $OS in
    fedora) pkg_from LAZYVIM ;;
    ubuntu)
      pkg_from LAZYVIM; ubuntu_aliases
      # 前の版は推奨として apt の古い neovim（0.9）を入れていた。自動で入ったものだけ外す（ピンのリリースを使う）
      if apt-mark showauto neovim 2>/dev/null | grep -qx neovim; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get remove -y -qq neovim neovim-runtime && note "apt の古い neovim を外した"
      fi
      ;;
  esac
  # Fedora の neovim は新しいのでそのまま。Ubuntu の apt は古い（LazyVim は 0.11 以上）のでピンのリリース
  if [[ $OS != fedora ]] || ! have nvim; then install_nvim; fi
  if allowed lazygit; then install_lazygit; else note "lazygit: 飛ばす（職場で許可が無い）"; fi
  have nvim || die "neovim が入らなかった"
  local v
  v=$(nvim --version | head -1 | grep -oE '[0-9]+\.[0-9]+' | head -1)
  if [[ $(printf '%s\n0.11\n' "$v" | sort -V | head -1) != 0.11 ]]; then
    warn "Neovim $v は 0.11 より古い: LazyVim が動かない"
  fi
  link_one .config/nvim
  log "LazyVim のプラグインを lazy-lock.json の版で入れる"
  nvim --headless "+Lazy! restore" +qa || warn "プラグインの導入が終わらなかった: nvim を一度開けば続きが入る"
}

# ---------------------------------------------------------------------------
# WSL: ~/.docker/config.json が無いと、docker は PATH にある認証ヘルパーを自動で使う。Windows の
# Rancher Desktop などの docker-credential-secretservice（/mnt/c/...、libsecret が無く動かない）を拾うと、
# イメージの取得が "error getting credentials" で失敗する（開発コンテナも作れない）。auths に項目があれば
# 自動で選ばないので、Docker Hub の空の項目を置く（認証情報はこのファイルに保存される。docker login 可）
docker_config_wsl() {
  is_wsl || return 0
  local cfg="$HOME/.docker/config.json" h p
  [[ -e $cfg ]] && return 0
  for h in secretservice pass; do
    p=$(command -v "docker-credential-$h" 2>/dev/null) || continue
    if [[ $p == /mnt/* ]]; then
      mkdir -p "$(dirname "$cfg")"
      printf '{\n  "auths": {\n    "https://index.docker.io/v1/": {}\n  }\n}\n' > "$cfg"
      note "Windows 側の $p を docker が使わないよう $cfg を置いた"
      return 0
    fi
  done
}

step_docker() {
  docker_config_wsl
  if [[ $(profile_name) == work ]]; then
    # 職場: Docker Engine は入れない。コンテナは Rancher Desktop（Windows。allow に rancher）の WSL 統合で
    if have docker && docker version >/dev/null 2>&1; then note "docker: 使える（Rancher Desktop など）"; return; fi
    if allowed rancher; then
      note "docker: Rancher Desktop の Preferences > WSL > Integrations でこのディストロを ON にする"
    else
      note "docker: 飛ばす（職場で rancher の許可が無い。Docker Engine・Docker Desktop は入れない）"
    fi
    return
  fi
  if have docker && docker version >/dev/null 2>&1; then
    note "docker: 使える状態なので飛ばす（Docker Desktop・Rancher Desktop の WSL 統合を含む）"
    return
  fi
  if is_wsl && [[ -d /mnt/wsl/docker-desktop || -d /mnt/wsl/rancher-desktop ]]; then
    warn "Docker Desktop / Rancher Desktop があるらしい: Engine は入れず、その設定の WSL Integration でこのディストロを ON にする"
    return
  fi
  log "docker: Docker Engine（docker-ce）。開発コンテナ（VS Code Dev Containers）用"
  case $OS in
    fedora)
      [[ -f /etc/yum.repos.d/docker-ce.repo ]] || \
        sudo dnf config-manager addrepo --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo
      ;;
    ubuntu)
      if [[ ! -f /etc/apt/sources.list.d/docker.list ]]; then
        sudo install -m 0755 -d /etc/apt/keyrings
        sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
        echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
          | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
        APT_UPDATED=
      fi
      ;;
    *) warn "docker: $OS は手で"; return ;;
  esac
  pkg docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  sudo systemctl enable --now docker
  sudo usermod -aG docker "$USER"
  note "docker グループは次のログインから（WSL: Windows で wsl --terminate <ディストロ>）"
}

# ---------------------------------------------------------------------------
# VS Code の拡張機能（Todo Tree）が使う ripgrep を、WSL の VS Code でも既定で使えるようにする。
# Todo Tree は VS Code 同梱の rg を node_modules/vscode-ripgrep か @vscode/ripgrep で探すが、今の VS Code には
# 無く（@vscode/ripgrep-universal）"Failed to find vscode-ripgrep" になる。Windows のユーザー設定の
# todo-tree.ripgrep.ripgrep（Windows の rg.exe）はリモートにも効くので、WSL のマシン設定（ユーザー設定より
# 優先）でディストロの rg を指す。開発コンテナは各リポジトリの devcontainer.json の settings で /usr/bin/rg を指す
VSCODE_RG_SETTINGS='{"todo-tree.ripgrep.ripgrep": "/usr/bin/rg"}'
vscode_ripgrep() {
  is_wsl || return 0
  # 職場では pkg で足さない（rg は packages-work.sh の基本に入っている）。無ければ設定もしない
  if [[ $(profile_name) == work ]]; then have rg || return 0; else pkg ripgrep jq; fi
  local f="$HOME/.vscode-server/data/Machine/settings.json" tmp
  mkdir -p "$(dirname "$f")"
  [[ -s $f ]] || echo '{}' > "$f"
  tmp=$(mktemp)
  # VS Code が書いた settings.json にはコメントがあることがある（jq は読めない）
  if jq --argjson add "$VSCODE_RG_SETTINGS" '. + $add' "$f" > "$tmp" 2>/dev/null; then
    if cmp -s "$tmp" "$f"; then rm -f "$tmp"; else mv "$tmp" "$f"; fi
    note "VS Code（WSL）: todo-tree.ripgrep.ripgrep = /usr/bin/rg（$f）"
  else
    rm -f "$tmp"
    warn "$f を読めない（コメント入り?）: 手で $VSCODE_RG_SETTINGS を足す"
  fi
}

# ---------------------------------------------------------------------------
# 開発コンテナを VS Code なしで（LazyVim で）使う: 公式の devcontainer CLI と devc（.local/bin/devc）
step_devc() {
  if ! { lazyvim_allowed && allowed rancher; }; then
    note "devc: 飛ばす（職場で nvim・lazyvim・rancher の許可が要る。代わり: VS Code の Dev Containers）"
    vscode_ripgrep
    return 0
  fi
  log "devc: devcontainer CLI（@devcontainers/cli）、devc（開発コンテナの中で LazyVim）、VS Code の ripgrep"
  pkg nodejs npm jq
  # npm のグローバルの置き場所は ~/.local（sudo なし）。公開から 7 日経った版
  npm_aged_install @devcontainers/cli
  have devcontainer || warn "devcontainer CLI が入らなかった"
  link_one .local/bin/devc
  vscode_ripgrep
  note "リポジトリの中で devc（nvim）、devc sh、devc rebuild。VS Code と同じコンテナを使う（docs/usage.md）"
}

# ---------------------------------------------------------------------------
step_wsl() {
  is_wsl || return 0
  log "wsl: systemd と wsl2-ssh-agent（SSH 鍵は Windows の ssh-agent に置く）"
  if ! grep -qE '^[[:space:]]*systemd[[:space:]]*=[[:space:]]*true' /etc/wsl.conf 2>/dev/null; then
    printf '\n[boot]\nsystemd=true\n' | sudo tee -a /etc/wsl.conf >/dev/null
    warn "/etc/wsl.conf で systemd を有効にした: Windows で wsl --shutdown してから、このステップをもう一度"
    return 0
  fi

  local unit="$HOME/.config/systemd/user/wsl2-ssh-agent.service"
  local run="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" rc=0
  mkdir -p "$HOME/.local/bin" "$(dirname "$unit")"
  install_wsl2_ssh_agent || true
  [[ -x $HOME/.local/bin/wsl2-ssh-agent ]] || { warn "wsl2-ssh-agent が無い"; return 0; }
  # PowerShell はラッパー経由（pwsh.exe を -NoProfile で。理由は .local/bin/wsl2-ssh-agent-pwsh）
  link_one .local/bin/wsl2-ssh-agent-pwsh
  # ソケットは専用のフォルダに置く: devc（.local/bin/devc）がフォルダごとコンテナへマウントするので、
  # エージェントが作り直したソケットもコンテナから見える。.zshenv と同じパス。
  # 調べるときは ExecStart に --verbose を足して journalctl --user -u wsl2-ssh-agent
  cat > "$unit" <<'EOF'
# linux/install-*.sh のステップ wsl が書く（手で直さない）
[Unit]
Description=wsl2-ssh-agent (Windows の ssh-agent を WSL へ中継)
ConditionUser=!root

[Service]
ExecStartPre=/usr/bin/mkdir -p %t/wsl2-ssh-agent
ExecStart=%h/.local/bin/wsl2-ssh-agent --foreground --socket=%t/wsl2-ssh-agent/agent.sock --powershell-path=%h/.local/bin/wsl2-ssh-agent-pwsh
# PowerShell を 3 回起動できないと、終了コード 0 で終わる（on-failure では戻らない）
Restart=always
RestartSec=5

[Install]
WantedBy=default.target
EOF
  systemctl --user daemon-reload
  systemctl --user enable wsl2-ssh-agent.service
  systemctl --user restart wsl2-ssh-agent.service
  # 前の版のソケット（$XDG_RUNTIME_DIR/wsl2-ssh-agent.sock）
  rm -f "$run/wsl2-ssh-agent.sock"
  # ログイン前（VS Code が WSL に繋いだだけの時）でもユーザーの systemd を動かす
  sudo loginctl enable-linger "$USER"
  sleep 1
  SSH_AUTH_SOCK="$run/wsl2-ssh-agent/agent.sock" ssh-add -l || rc=$?
  case $rc in
    0) note "Windows の ssh-agent の鍵が見える。開いている端末と VS Code の WSL ウィンドウは開き直す（SSH_AUTH_SOCK が変わった）" ;;
    1) warn "Windows の ssh-agent に鍵が無い: ステップ keys（旧ディストロからなら MIGRATE_FROM=<名前>）" ;;
    *) warn "wsl2-ssh-agent に繋がらない: journalctl --user -u wsl2-ssh-agent（pwsh.exe が無ければステップ windows）" ;;
  esac
}

# ---------------------------------------------------------------------------
# WSL から Windows の PowerShell を呼ぶ（出力の CR を落とす）
win() { powershell.exe -NoProfile -NonInteractive -Command "$@" | tr -d '\r'; }

step_windows() {
  is_wsl || return 0
  have powershell.exe || { warn "windows: Windows のコマンドが呼べない（/etc/wsl.conf の [interop]）"; return 0; }
  log "windows: Windows 側の ssh-agent サービス（アプリ・フォント・端末の設定は windows/setup-*.ps1）"
  local status
  status=$(win '(Get-Service ssh-agent -ErrorAction SilentlyContinue).Status')
  if [[ -z $status ]]; then
    warn "Windows に OpenSSH クライアントが無い: 設定 > システム > オプション機能 > OpenSSH クライアント"
  elif [[ $status != Running ]]; then
    note "ssh-agent サービスを自動起動にする（UAC の確認が出る）"
    win "Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile','-Command','Set-Service ssh-agent -StartupType Automatic; Start-Service ssh-agent'"
  fi
  note "ssh-agent: $(win '(Get-Service ssh-agent -ErrorAction SilentlyContinue).Status')"
  # win32yank（Neovim のクリップボード）と PowerShell 7（wsl2-ssh-agent が使う）は windows/setup-*.ps1 が入れる
  win 'if (Get-Command pwsh.exe -ErrorAction SilentlyContinue) { "yes" }' | grep -q yes \
    || warn "Windows に PowerShell 7 が無い: Windows 側で windows/setup-*.ps1 を実行する（wsl2-ssh-agent が使う）"
  have win32yank.exe || warn "win32yank.exe が無い: Windows 側で windows/setup-*.ps1（Neovim のクリップボード）"
}

# ---------------------------------------------------------------------------
# 職場の Claude Code は会社の Amazon Bedrock を使う（Anthropic のアカウントではなく）。~/.claude/settings.json の env に
# Bedrock を使う・余計な通信（利用状況・エラー報告・自動更新）をしない、の 3 つだけを足す（ほかの設定は残す）。
# リージョン・AWS の認証（AWS_REGION・AWS_PROFILE など）・モデルは会社ごとに違うので、ここには書かない
claude_bedrock() {
  local f="$HOME/.claude/settings.json" tmp
  mkdir -p "$HOME/.claude"
  [[ -s $f ]] || echo '{}' > "$f"
  tmp=$(mktemp)
  if jq '.env = ((.env // {}) + {CLAUDE_CODE_USE_BEDROCK: "1", CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC: "1", DISABLE_AUTOUPDATER: "1"})' \
      "$f" > "$tmp"; then
    cmp -s "$tmp" "$f" || cat "$tmp" > "$f"
  else
    warn "$f を読めない（JSON の誤り?）: 手で env に CLAUDE_CODE_USE_BEDROCK=1 などを足す"
  fi
  rm -f "$tmp"
  note "Claude Code: Bedrock を使う設定（$f）。AWS_REGION と認証（AWS_PROFILE・aws sso login など）は会社の手順で"
  note "  ~/.zshrc.local か $f の env に書く（リポジトリには書かない）"
}

step_ai() {
  # 職場では、許可が出たものだけ（allow に claude / codex）。職場の AI は会社が決めたもの（Microsoft 365 Copilot・
  # Cowork・Claude Code on Bedrock）で、それ以外は届け出が要る
  if ! allowed claude && ! allowed codex; then note "ai: 飛ばす（職場で claude・codex の許可が無い）"; return 0; fi
  log "ai: Claude Code と Codex の CLI、切り替えコマンド ai（.local/bin/ai）"
  # Claude Code: 公式のネイティブインストーラ（~/.local/bin/claude。更新は claude 自身。
  # 遅らせたいときは ~/.claude/settings.json に "autoUpdatesChannel": "stable"）
  if allowed claude; then
    have claude || curl -fsSL https://claude.ai/install.sh | bash
    if [[ $(profile_name) == work ]]; then claude_bedrock; fi
  fi
  # Codex: npm（公開から 7 日経った版）
  if allowed codex; then pkg nodejs npm; have codex || npm_aged_install @openai/codex; fi
  link_one .local/bin/ai
  if [[ ! -s ${XDG_CONFIG_HOME:-$HOME/.config}/ai/default ]]; then
    mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/ai"
    { allowed claude && echo claude || echo codex; } > "${XDG_CONFIG_HOME:-$HOME/.config}/ai/default"
  fi
  allowed claude && ! have claude && warn "claude が入らなかった"
  allowed codex && ! have codex && warn "codex が入らなかった"
  if [[ $(profile_name) == work ]]; then
    if allowed codex; then note "ログイン: codex login（Claude Code は Bedrock なのでログインしない）"; fi
  else
    note "ログイン: claude（初回起動時）/ codex login"
  fi
  note "切り替え: ai use codex、確認: ai status（docs/usage.md）"
}

# ---------------------------------------------------------------------------
step_migrate() {
  is_wsl || return 0
  local from=${MIGRATE_FROM:-}
  if [[ -z $from ]]; then note "migrate: MIGRATE_FROM=<旧ディストロ名> が無いので飛ばす"; return 0; fi
  have wsl.exe || die "wsl.exe が呼べない"
  # wsl.exe -l は UTF-16 で出すので NUL と CR を落として比べる
  wsl.exe --list --quiet | tr -d '\0\r' | grep -qxF "$from" || die "WSL のディストロ $from が無い（wsl.exe -l -q）"

  log "migrate: $from から設定（$MIGRATE_ITEMS）"
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  wsl.exe -d "$from" --cd '~' -- sh -c "ls -d $MIGRATE_ITEMS 2>/dev/null | tar czpf - -T -" \
    | tar xzpf - -C "$HOME"
  note "プロジェクトは移さない: ~/src などに git clone し、.env のような追跡外のファイルは手で"
}

# ---------------------------------------------------------------------------
# Windows の ~/.ssh（%USERPROFILE%\.ssh）にある秘密鍵を Windows の ssh-agent に登録する。鍵の名前は
# スクリプトに書かない: 1 行目が「-----BEGIN ... PRIVATE KEY-----」のファイルを全部（.ppk は WinSSH-Pageant 用なので見ない）。
# 鍵がディストロの ~/.ssh にしか無いときは、先に Windows の ~/.ssh へコピーしておく。
# 登録済みの鍵（指紋が ssh-add.exe -l にある）は飛ばすので、パスフレーズは初回だけ聞かれる
step_keys() {
  is_wsl || return 0
  have powershell.exe || { warn "keys: Windows のコマンドが呼べない"; return 0; }
  local winhome winuser ssh_add listed f name pub fp n=0
  ssh_add="$(wslpath "$(win '$env:WINDIR')")/System32/OpenSSH/ssh-add.exe"
  [[ -x $ssh_add ]] || { warn "Windows の ssh-add.exe が無い（ステップ windows を先に）"; return 0; }
  winhome=$(wslpath "$(win '$env:USERPROFILE')")
  winuser=$(win '$env:USERNAME')
  log "keys: Windows の ~/.ssh（$winhome/.ssh）の秘密鍵を Windows の ssh-agent へ"
  listed=$("$ssh_add" -l 2>/dev/null | tr -d '\r' || true)
  for f in "$winhome"/.ssh/*; do
    [[ -f $f && $f != *.pub && $f != *.ppk ]] || continue
    head -n 1 "$f" 2>/dev/null | grep -qE '^-----BEGIN [A-Z ]*PRIVATE KEY-----' || continue
    n=$((n + 1))
    name=${f##*/}
    # 指紋は公開鍵から（<鍵>.pub か、拡張子を外した <鍵>.pub）。無ければ秘密鍵から（暗号化されていると読めない）
    pub=
    if [[ -f $f.pub ]]; then pub=$f.pub; elif [[ -f ${f%.*}.pub ]]; then pub=${f%.*}.pub; fi
    fp=$(ssh-keygen -lf "${pub:-$f}" 2>/dev/null </dev/null | awk '{print $2}' || true)
    if [[ -n $fp && $listed == *"$fp"* ]]; then note "$name: 登録済み"; continue; fi
    # Windows の OpenSSH は他人が読める秘密鍵を拒むので、自分だけ読めるようにする
    icacls.exe "$(wslpath -w "$f")" /inheritance:r /grant:r "$winuser:(R)" >/dev/null
    "$ssh_add" "$(wslpath -w "$f")" || warn "$name を登録できなかった"   # パスフレーズを聞かれる
  done
  ((n)) || note "Windows の ~/.ssh に秘密鍵が無い（登録済みの鍵だけ使う）"
  "$ssh_add" -l || true
  note "Windows の ssh-agent は鍵を暗号化して保持する（再起動後も有効）。確認後、$winhome/.ssh の秘密鍵はバックアップへ移してよい"
}

# ---------------------------------------------------------------------------
# fcitx5 の切り替えキーを Alt+`（Windows の日本語 IME と同じ。US 配列）に。既定の Ctrl+Space は
# WezTerm の Leader と LazyVim の補完が使うので外す。fcitx5 が自分で書くファイルなので、その段だけ書き換える
fcitx5_trigger() {
  local cfg="$HOME/.config/fcitx5/config" tmp
  mkdir -p "$(dirname "$cfg")"
  [[ -f $cfg ]] || printf '[Hotkey]\nEnumerateWithTriggerKeys=True\n' > "$cfg"
  tmp=$(mktemp)
  awk '
    /^\[Hotkey\/TriggerKeys\]$/ { print; print "0=Alt+grave"; skip = 1; done = 1; next }
    /^\[/ { skip = 0 }
    skip && /^[0-9]+=/ { next }
    { print }
    END { if (!done) { print ""; print "[Hotkey/TriggerKeys]"; print "0=Alt+grave" } }
  ' "$cfg" > "$tmp" && mv "$tmp" "$cfg"
  note "fcitx5: 切り替えは Alt+\`（$cfg。fcitx5 を再起動すると効く）"
}

step_native() {
  is_wsl && return 0
  [[ $OS == fedora ]] || { note "native: Fedora 以外は飛ばす"; return 0; }
  log "native: RPM Fusion・コーデック・Mozc と SKK・デュアルブートの時計"
  local rel
  rel=$(rpm -E %fedora)
  rpm -q rpmfusion-free-release >/dev/null 2>&1 || sudo dnf install -y \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$rel.noarch.rpm"
  rpm -q rpmfusion-nonfree-release >/dev/null 2>&1 || sudo dnf install -y \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$rel.noarch.rpm"
  # RPM Fusion の手順どおり: 機能を削った ffmpeg-free を本物に入れ替え、マルチメディア一式を更新
  sudo dnf swap -y ffmpeg-free ffmpeg --allowerasing || warn "ffmpeg の入れ替えに失敗"
  sudo dnf update -y @multimedia --setopt=install_weak_deps=False \
    --exclude=PackageKit-gstreamer-plugin || warn "@multimedia の更新に失敗"

  # 日本語入力: GNOME は ibus（GNOME に組み込み）、それ以外（COSMIC・KDE など）は fcitx5。IM=ibus|fcitx5 で指定可
  local im=${IM:-}
  if [[ -z $im ]]; then
    if rpm -q gnome-shell >/dev/null 2>&1 && ! is_cosmic; then im=ibus; else im=fcitx5; fi
  fi
  if [[ $im == ibus ]]; then
    pkg ibus-mozc ibus-skk skkdic
    note "設定 > キーボード > 入力ソース に「日本語 (Mozc)」と「日本語 (SKK)」を足す"
  else
    pkg fcitx5 fcitx5-mozc fcitx5-skk fcitx5-configtool fcitx5-autostart skkdic
    fcitx5_trigger
    note "fcitx5-configtool で Mozc と SKK を足す（COSMIC は fcitx5-autostart で自動起動）"
  fi

  # デュアルブート（と USB SSD でほかの PC に挿すとき）: Windows と同じく RTC を現地時刻で持つ。
  # Windows 側を UTC にする方法（RealTimeIsUniversal）は、挿す PC ごとに設定が要るので採らない
  sudo timedatectl set-local-rtc 1 --adjust-system-clock
  note "RTC を現地時刻にした（timedatectl の警告は承知の上。理由は docs/fedora-plan.md）"
}


wezterm_fedora() {
  log "wezterm: $WEZTERM_COPR（ビルドから $COOLDOWN_DAYS 日経った版）"
  dnf copr list 2>/dev/null | grep -q "$WEZTERM_COPR" || sudo dnf copr enable -y "$WEZTERM_COPR"
  local evr
  evr=$(wezterm_aged_evr)
  if [[ -z $evr ]]; then warn "wezterm: $COOLDOWN_DAYS 日経ったビルドが無い（次の update.sh で）"; return 1; fi
  if [[ $(rpm -q --qf '%{evr}' wezterm 2>/dev/null) == "$evr" ]]; then
    note "wezterm $evr（入っている）"
  else
    sudo dnf install -y "wezterm-$evr"
  fi
}

# Ubuntu（AI ラボのデスクトップなど）: 作者の apt リポジトリの nightly（Fedora の COPR と同じ系統）。
# 7 日経った nightly が残っていなければ、同じリポジトリの安定版 wezterm（古いが 7 日の条件は満たす）
wezterm_ubuntu() {
  log "wezterm: apt.fury.io/wez の wezterm-nightly（ビルド日から $COOLDOWN_DAYS 日経った版）"
  if [[ ! -f $WEZTERM_APT_LIST ]]; then
    have gpg || pkg gnupg
    curl -fsSL https://apt.fury.io/wez/gpg.key | sudo gpg --yes --dearmor -o "$WEZTERM_APT_KEYRING"
    echo "deb [signed-by=$WEZTERM_APT_KEYRING] https://apt.fury.io/wez/ * *" | sudo tee "$WEZTERM_APT_LIST" >/dev/null
  fi
  sudo apt-get update -qq
  local ver
  ver=$(wezterm_aged_deb)
  if [[ -n $ver ]]; then
    if [[ $(dpkg-query -W -f='${Version}' wezterm-nightly 2>/dev/null) == "$ver" ]]; then
      note "wezterm-nightly $ver（入っている）"
    else
      sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "wezterm-nightly=$ver"
    fi
  elif dpkg-query -W wezterm-nightly >/dev/null 2>&1; then
    note "wezterm-nightly: $COOLDOWN_DAYS 日経った新しい版が無いので、入っている版のまま"
  else
    warn "wezterm-nightly: $COOLDOWN_DAYS 日経った版がリポジトリに無い。安定版の wezterm を入れる（新しい設定の一部が効かないことがある）"
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq wezterm
  fi
}

step_wezterm() {
  is_wsl && return 0
  allowed wezterm || { note "wezterm: 飛ばす（許可が無い）"; return 0; }
  case $OS in
    fedora) wezterm_fedora || return 0 ;;
    ubuntu) wezterm_ubuntu ;;
    *) note "wezterm: Fedora・Ubuntu 以外は https://wezterm.org/install/linux.html"; return 0 ;;
  esac
  link_one .config/wezterm
  # プラグインはロックの版（WezTerm の起動時にも確かめるが、先に置いておく）
  have nvim && cooldown apply-wezterm || true
}

# ---------------------------------------------------------------------------
# kanata（ネイティブ）: CapsLock を「単独で Esc、押したままで Ctrl」に（.config/kanata/kanata.kbd。Windows と同じ）。
# uinput に書けるよう、uinput グループと udev の決まりを作り、systemd のユーザーサービスで動かす
step_kanata() {
  is_wsl && return 0
  allowed kanata || { note "kanata: 飛ばす（許可が無い）。代わり: docs/work-fallbacks.md"; return 0; }
  log "kanata: CapsLock = 単独で Esc / 押したままで Ctrl"
  install_kanata
  link_one .config/kanata
  "$HOME/.local/bin/kanata" --check --cfg "$HOME/.config/kanata/kanata.kbd" >/dev/null || die "kanata の設定に誤り"
  getent group uinput >/dev/null || sudo groupadd --system uinput
  id -nG "$USER" | grep -qw input || { sudo usermod -aG input "$USER"; note "input グループに入った（次のログインから）"; }
  id -nG "$USER" | grep -qw uinput || { sudo usermod -aG uinput "$USER"; note "uinput グループに入った（次のログインから）"; }
  local rule=/etc/udev/rules.d/99-kanata-uinput.rules
  if [[ ! -f $rule ]]; then
    echo 'KERNEL=="uinput", MODE="0660", GROUP="uinput", OPTIONS+="static_node=uinput"' | sudo tee "$rule" >/dev/null
    sudo udevadm control --reload-rules && sudo udevadm trigger
  fi
  echo uinput | sudo tee /etc/modules-load.d/uinput.conf >/dev/null
  sudo modprobe uinput || true
  local unit="$HOME/.config/systemd/user/kanata.service"
  mkdir -p "$(dirname "$unit")"
  cat > "$unit" <<'EOF'
# linux/install-*.sh のステップ kanata が書く（手で直さない）
[Unit]
Description=kanata（キーの割り当て。~/.config/kanata/kanata.kbd）

[Service]
ExecStart=%h/.local/bin/kanata --cfg %h/.config/kanata/kanata.kbd
Restart=on-failure
RestartSec=3

[Install]
WantedBy=default.target
EOF
  systemctl --user daemon-reload
  systemctl --user enable kanata.service
  # グループが効くのは次のログインから。今のログインで動かなければ、ログインし直せば動く
  systemctl --user restart kanata.service || warn "kanata が起動しない: ログインし直してから systemctl --user status kanata"
}

# ---------------------------------------------------------------------------
# COSMIC: Super+T の端末を WezTerm に。ほかの COSMIC の既定のキー（Super＋…、Alt+Tab、Alt+F4）は
# WezTerm・Neovim のキー（Ctrl / Alt / Leader）とぶつからないのでそのまま（docs/keybindings.md）。
# cosmic-config はファイルを書き換えるとき置き換える（リンクは切れる）ので、コピーする
step_cosmic() {
  is_wsl && return 0
  is_cosmic || { note "cosmic: COSMIC ではないので飛ばす"; return 0; }
  log "cosmic: Super+T を WezTerm に"
  local dir="$HOME/.config/cosmic/com.system76.CosmicSettings.Shortcuts/v1" f
  f="$dir/system_actions"
  mkdir -p "$dir"
  if ! have wezterm; then warn "wezterm が無い（ステップ wezterm）: Super+T は COSMIC Terminal のまま"; return 0; fi
  if [[ -f $f ]] && ! grep -q 'Terminal:' "$f"; then
    warn "$f に自分の設定があるので触らない: 手で Terminal: \"wezterm\" を足す"
  elif [[ -f $f ]]; then
    sed -i -E 's/Terminal: *"[^"]*"/Terminal: "wezterm"/' "$f"
  else
    printf '{\n    Terminal: "wezterm",\n}\n' > "$f"
  fi
  note "COSMIC: Super+T = WezTerm（$f）"
}

# ---------------------------------------------------------------------------
main() {
  [[ $EUID -ne 0 ]] || die "root ではなく自分のユーザーで実行する（必要な所は sudo を使う）"
  [[ $OS != unknown || -n ${SKIP_OS_CHECK:-} ]] || die "Fedora / Ubuntu / Arch ではない"
  local steps=("$@") s
  ((${#steps[@]})) || steps=("${ALL_STEPS[@]}")
  for s in "${steps[@]}"; do
    declare -F "step_$s" >/dev/null || die "知らないステップ: $s（ステップ: ${ALL_STEPS[*]}）"
  done
  if is_wsl; then log "$OS（WSL: ${WSL_DISTRO_NAME:-?}）として実行"; else log "$OS（ネイティブ）として実行"; fi
  [[ ${steps[*]} == link ]] || sudo -v
  # jq はピンを読むのに要る
  have jq || pkg jq
  # 職場: 許可（allow）の表を聞く（allow.json。DOTFILES_NO_WIZARD=1 で聞かない）。自宅: profile.json に home と書く
  [[ ${steps[*]} == link ]] || { allow_wizard; save_home_profile; }
  for s in "${steps[@]}"; do "step_$s"; done
  log "完了。新しい端末を開く（または exec zsh）。ネイティブは入力メソッドとキーのために再起動する"
}

main "$@"
