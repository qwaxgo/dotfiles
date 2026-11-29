#!/usr/bin/env bash
# Fedora のセットアップ（WSL とネイティブの両方）。ディストロ自体は入れてある前提。
# 自分のユーザーで実行（必要な所だけ sudo）:
#   ~/.dotfiles/fedora/install.sh                            # このマシンに要るステップを全部
#   MIGRATE_FROM=archlinux ~/.dotfiles/fedora/install.sh     # WSL: 旧ディストロから設定と鍵も移す
#   ~/.dotfiles/fedora/install.sh zsh link                   # 指定したステップだけ
#   SKIP_OS_CHECK=1 ~/src/dotfiles/fedora/install.sh link windows keys wsl
#                                                            # 移行前の Arch で wsl2-ssh-agent に切り替える
# ステップ（この順に実行）: base locale fonts zsh link lazyvim ai docker windows migrate keys wsl native
#   WSL では fonts と native を、ネイティブでは windows・migrate・keys・wsl を飛ばす。
#   windows・migrate・keys は WSL から Windows のコマンドを呼ぶ（interop）。どのステップも何度実行してもよい。
# ディスクの分割・フォーマット・マウントはしない（ネイティブの USB SSD 化は fedora/portable-usb.sh）。
# 計画と判断の理由: docs/fedora-plan.md
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
ALL_STEPS=(base locale fonts zsh link lazyvim ai docker windows migrate keys wsl native)
# migrate: 旧ディストロの ~ から持ってくるもの（秘密鍵は Windows の ssh-agent へ。~/.gitconfig は
# 使わない（git の設定は ~/.config/git）。~/.zshrc.local は Arch の keychain 用なので持ってこない）
# .codex: Codex のログインと設定。.config/ai: ai コマンドの既定
MIGRATE_ITEMS=".claude .codex .config/ai .config/gh .config/git .ssh/config .ssh/known_hosts .zsh_history"
# このスクリプトの中でも ~/.local/bin（claude・codex・wsl2-ssh-agent）を見つけられるように
export PATH="$HOME/.local/bin:$PATH"
SSH_KEYS=${SSH_KEYS:-"id_ed25519_github id_ed25519_raspi"}
# ~ に張るリンク（.local/bin/* は step_link で足す）。~/.zshrc.local はマシンごとなので張らない
LINKS=(.zshrc .zshenv .zsh_plugins.txt .config/starship.toml .config/zsh .config/nvim)

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
note() { printf '\033[1;32m  ->\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }

# WSL の上のコンテナ（docker run fedora など）はカーネル名に microsoft が付くが、WSL としては扱わない
in_container() { [[ -f /.dockerenv || -f /run/.containerenv ]]; }
is_wsl() {
  [[ -n ${WSL_DISTRO_NAME:-} ]] && return 0
  ! in_container && grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null
}
has_systemd() { [[ -d /run/systemd/system ]]; }
have()        { command -v "$1" >/dev/null 2>&1; }
# dnf5: このリリースに無いパッケージは飛ばす（dnf が報告する）。必須のものは後で have で確かめる
# Arch（移行前に windows・keys・wsl を先に済ませるとき）は pacman
pkg() {
  if have dnf; then sudo dnf install -y --skip-unavailable "$@"
  elif have pacman; then sudo pacman -S --needed --noconfirm "$@"
  else die "dnf も pacman も無い: $* を手で入れる"; fi
}

# ---------------------------------------------------------------------------
step_base() {
  log "base: 更新と共通パッケージ"
  sudo dnf upgrade -y --refresh
  pkg dnf5-plugins git curl wget unzip tar xz gzip which findutils procps-ng fontconfig \
      zsh openssh-clients gcc gcc-c++ make jq python3 nodejs npm \
      ripgrep fd-find fzf bat eza zoxide vim-enhanced glibc-langpack-en
}

# ---------------------------------------------------------------------------
step_locale() {
  log "locale: 日本語化（フォント・メッセージ・タイムゾーン）。ホームのフォルダ名は英語のまま"
  pkg langpacks-ja glibc-langpack-ja man-pages-ja \
      google-noto-sans-cjk-fonts google-noto-serif-cjk-fonts google-noto-sans-mono-cjk-vf-fonts
  if has_systemd; then
    sudo localectl set-locale LANG=ja_JP.UTF-8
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

# HackGen の最新リリースの NF 版 zip を展開し、HackGen Console NF の .ttf を $1 に置く
# （同じ zip の HackGen35 は字幅が 3:5 の別ファミリーなので除く）
fetch_hackgen() {
  local out=$1 tmp url
  { have jq && have unzip; } || pkg jq unzip
  tmp=$(mktemp -d)
  url=$(curl -fsSL https://api.github.com/repos/yuru7/HackGen/releases/latest \
    | jq -r '.assets[] | select(.name | test("^HackGen_NF_v.*\\.zip$")) | .browser_download_url' | head -1)
  [[ -n $url ]] || { rm -rf "$tmp"; die "HackGen の NF 版が見つからない（github.com/yuru7/HackGen/releases）"; }
  curl -fL -o "$tmp/hackgen.zip" "$url"
  unzip -q "$tmp/hackgen.zip" -d "$tmp"
  mkdir -p "$out"
  find "$tmp" -name 'HackGenConsoleNF-*.ttf' -exec cp {} "$out/" \;
  rm -rf "$tmp"
  compgen -G "$out/HackGenConsoleNF-*.ttf" >/dev/null || die "zip に HackGenConsoleNF-*.ttf が無い"
}

step_fonts() {
  if is_wsl; then
    note "fonts: WSL では飛ばす（端末は Windows Terminal なので、フォントは Windows 側: ステップ windows）"
    return
  fi
  log "fonts: $FONT_NAME（端末・LazyVim。eza・starship のアイコン入り）"
  if fc-list | grep -q "$FONT_NAME"; then note "入っている"; return; fi
  local tmp
  tmp=$(mktemp -d)
  fetch_hackgen "$tmp"
  sudo mkdir -p /usr/local/share/fonts/HackGenConsoleNF
  sudo cp "$tmp"/*.ttf /usr/local/share/fonts/HackGenConsoleNF/
  rm -rf "$tmp"
  sudo fc-cache -f
  note "端末（GNOME Terminal / Ptyxis / Konsole）のフォントを「$FONT_NAME」にする"
}

# ---------------------------------------------------------------------------
step_zsh() {
  log "zsh: antidote・starship・ログインシェル"
  pkg zsh zoxide eza
  if [[ -d $HOME/.antidote/.git ]]; then
    git -C "$HOME/.antidote" pull --ff-only --quiet
  else
    git clone --depth=1 https://github.com/mattmc3/antidote.git "$HOME/.antidote"
  fi
  # starship は Fedora の公式リポジトリに無いので公式のインストーラ（/usr/local/bin）
  have starship || curl -fsSL https://starship.rs/install.sh | sh -s -- -y
  have eza || warn "eza が入らなかった: ls は素の ls のまま（.zshrc は eza が無ければ alias しない）"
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
  for rel in "${LINKS[@]}"; do link_one "$rel"; done
  for f in "$DOTFILES_DIR"/.local/bin/*; do link_one ".local/bin/$(basename "$f")"; done
}

# ---------------------------------------------------------------------------
step_lazyvim() {
  log "lazyvim: Neovim と LazyVim が使うもの"
  pkg neovim git gcc make unzip curl ripgrep fd-find fzf tree-sitter-cli nodejs npm \
      python3-neovim wl-clipboard
  if ! have lazygit; then
    { sudo dnf copr enable -y dejan/lazygit && pkg lazygit; } || warn "lazygit が入らなかった（LazyVim の <leader>gg が使えない）"
  fi
  have nvim || die "neovim が入らなかった"
  local v
  v=$(nvim --version | head -1 | grep -oE '[0-9]+\.[0-9]+' | head -1)
  # LazyVim は Neovim 0.11 以上が要る
  if [[ $(printf '%s\n0.11\n' "$v" | sort -V | head -1) != 0.11 ]]; then
    warn "Neovim $v は 0.11 より古い: LazyVim が動かない"
  fi
  link_one .config/nvim
  log "LazyVim のプラグインを入れる（初回起動）"
  nvim --headless "+Lazy! sync" +qa || warn "プラグインの導入が終わらなかった: nvim を一度開けば続きが入る"
}

# ---------------------------------------------------------------------------
step_docker() {
  if have docker && docker version >/dev/null 2>&1; then
    note "docker: 使える状態なので飛ばす（Docker Desktop の WSL 統合を含む）"
    return
  fi
  if is_wsl && [[ -d /mnt/wsl/docker-desktop ]]; then
    warn "Docker Desktop があるらしい: Engine は入れず、Docker Desktop の Settings > Resources > WSL Integration でこのディストロを ON にする"
    return
  fi
  log "docker: Docker Engine（docker-ce）。開発コンテナ（VS Code Dev Containers）用"
  if [[ ! -f /etc/yum.repos.d/docker-ce.repo ]]; then
    sudo dnf config-manager addrepo --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo
  fi
  pkg docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  sudo systemctl enable --now docker
  sudo usermod -aG docker "$USER"
  note "docker グループは次のログインから（WSL: Windows で wsl --terminate <ディストロ>）"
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

  local bin="$HOME/.local/bin/wsl2-ssh-agent" unit="$HOME/.config/systemd/user/wsl2-ssh-agent.service"
  local sock="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/wsl2-ssh-agent.sock"
  mkdir -p "$(dirname "$bin")" "$(dirname "$unit")"
  curl -fL -o "$bin" https://github.com/mame/wsl2-ssh-agent/releases/latest/download/wsl2-ssh-agent \
    || { warn "wsl2-ssh-agent を取得できなかった"; return 0; }
  chmod 755 "$bin"
  # 同梱の systemd unit（ExecStart は /usr/bin を指すので ~/.local/bin に直す）
  curl -fL -o "$unit" \
    https://raw.githubusercontent.com/mame/wsl2-ssh-agent/main/extras/systemd/user/wsl2-ssh-agent.service \
    || { warn "unit を取得できなかった: ~/.zshrc 経由（.config/zsh/ssh-agent.zsh）で起動する"; return 0; }
  sed -i "s|/usr/bin/wsl2-ssh-agent|$bin|g" "$unit"
  grep -q "$bin" "$unit" || warn "$unit の ExecStart を確認する"
  systemctl --user daemon-reload
  systemctl --user enable --now wsl2-ssh-agent.service
  # ログイン前（VS Code が WSL に繋いだだけの時）でもユーザーの systemd を動かす
  sudo loginctl enable-linger "$USER"
  if SSH_AUTH_SOCK="$sock" ssh-add -l; then
    note "Windows の ssh-agent の鍵が見える"
  else
    warn "鍵が見えない: ステップ keys（旧ディストロからなら MIGRATE_FROM=<名前>）"
  fi
}

# ---------------------------------------------------------------------------
# WSL から Windows の PowerShell を呼ぶ（出力の CR を落とす）
win() { powershell.exe -NoProfile -NonInteractive -Command "$@" | tr -d '\r'; }

step_windows() {
  is_wsl || return 0
  have powershell.exe || { warn "windows: Windows のコマンドが呼べない（/etc/wsl.conf の [interop]）"; return 0; }
  log "windows: Windows 側の ssh-agent サービス・$FONT_NAME・win32yank"
  local status id
  status=$(win '(Get-Service ssh-agent -ErrorAction SilentlyContinue).Status')
  if [[ -z $status ]]; then
    warn "Windows に OpenSSH クライアントが無い: 設定 > システム > オプション機能 > OpenSSH クライアント"
  elif [[ $status != Running ]]; then
    note "ssh-agent サービスを自動起動にする（UAC の確認が出る）"
    win "Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile','-Command','Set-Service ssh-agent -StartupType Automatic; Start-Service ssh-agent'"
  fi
  note "ssh-agent: $(win '(Get-Service ssh-agent -ErrorAction SilentlyContinue).Status')"
  windows_font
  # win32yank: Neovim のクリップボード（clip.exe は日本語が化ける）
  if have winget.exe; then
    winget.exe install --id equalsraf.win32yank -e --accept-source-agreements --accept-package-agreements \
      || warn "winget equalsraf.win32yank: 失敗か導入済み（winget list win32yank で確認）"
  else
    warn "winget が無い: win32yank を手で入れる（github.com/equalsraf/win32yank）"
  fi
}

# HackGen Console NF を Windows にユーザー単位で入れる（管理者権限なし）:
# %LOCALAPPDATA%\Microsoft\Windows\Fonts に置き、HKCU のフォント一覧に登録
windows_font() {
  local fonts reg f base
  fonts="$(wslpath "$(win '$env:LOCALAPPDATA')")/Microsoft/Windows/Fonts"
  if compgen -G "$fonts/HackGenConsoleNF-*.ttf" >/dev/null; then
    note "$FONT_NAME: Windows に入っている"
  else
    fetch_hackgen "$fonts"
    reg='HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    for f in "$fonts"/HackGenConsoleNF-*.ttf; do
      base=$(basename "$f" .ttf)   # HackGenConsoleNF-Bold -> HackGen Console NF Bold (TrueType)
      win "New-ItemProperty -Path '$reg' -Name '$FONT_NAME ${base#HackGenConsoleNF-} (TrueType)' -Value '$(wslpath -w "$f")' -PropertyType String -Force | Out-Null"
    done
    note "$FONT_NAME を Windows に入れた"
  fi
  note "Windows Terminal を開き直し、設定 > Fedora のプロファイル > 外観 > フォント: $FONT_NAME"
}

# ---------------------------------------------------------------------------
step_ai() {
  log "ai: Claude Code と Codex の CLI、切り替えコマンド ai（.local/bin/ai）"
  pkg nodejs npm
  # Claude Code: 公式のネイティブインストーラ（~/.local/bin/claude。claude update で更新）
  have claude || curl -fsSL https://claude.ai/install.sh | bash
  # Codex: npm。グローバルの置き場所を ~/.local にして sudo なしで入れる（~/.local/bin は PATH にある）
  [[ $(npm config get prefix) == "$HOME/.local" ]] || npm config set prefix "$HOME/.local"
  have codex || npm install -g @openai/codex
  link_one .local/bin/ai
  if [[ ! -s ${XDG_CONFIG_HOME:-$HOME/.config}/ai/default ]]; then
    mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/ai"
    echo claude > "${XDG_CONFIG_HOME:-$HOME/.config}/ai/default"
  fi
  have claude || warn "claude が入らなかった"
  have codex || warn "codex が入らなかった"
  note "ログイン: claude（初回起動時）/ codex login。切り替え: ai use codex、確認: ai status（docs/usage.md）"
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
# SSH 鍵（$SSH_KEYS）を Windows の ssh-agent に登録する。読む場所は MIGRATE_FROM があればその
# ディストロの ~/.ssh、無ければこのディストロの ~/.ssh（Arch で先に済ませるとき）。
# 登録済みの鍵（公開鍵の指紋が ssh-add.exe -l にある）は飛ばすので、パスフレーズは初回だけ聞かれる
step_keys() {
  is_wsl || return 0
  have powershell.exe || { warn "keys: Windows のコマンドが呼べない"; return 0; }
  local from=${MIGRATE_FROM:-} winhome winuser ssh_add listed k dst fp
  ssh_add="$(wslpath "$(win '$env:WINDIR')")/System32/OpenSSH/ssh-add.exe"
  [[ -x $ssh_add ]] || { warn "Windows の ssh-add.exe が無い（ステップ windows を先に）"; return 0; }
  log "keys: ${from:-このディストロ} の SSH 鍵（$SSH_KEYS）を Windows の ssh-agent へ"
  # src_cat <ファイル>: ~/.ssh/<ファイル> を標準出力へ（無ければ失敗）
  src_cat() {
    if [[ -n $from ]]; then wsl.exe -d "$from" --cd '~' -- cat ".ssh/$1" 2>/dev/null
    else cat "$HOME/.ssh/$1" 2>/dev/null; fi
  }
  winhome=$(wslpath "$(win '$env:USERPROFILE')")
  winuser=$(win '$env:USERNAME')
  listed=$("$ssh_add" -l 2>/dev/null | tr -d '\r' || true)
  mkdir -p "$winhome/.ssh"
  for k in $SSH_KEYS; do
    fp=$(src_cat "$k.pub" | ssh-keygen -lf - 2>/dev/null | awk '{print $2}' || true)
    if [[ -n $fp && $listed == *"$fp"* ]]; then note "$k: 登録済み"; continue; fi
    dst="$winhome/.ssh/$k"
    if ! src_cat "$k" > "$dst" || [[ ! -s $dst ]]; then
      rm -f "$dst"; warn "${from:-このディストロ} に ~/.ssh/$k が無い"; continue
    fi
    src_cat "$k.pub" > "$dst.pub" || rm -f "$dst.pub"
    # Windows の OpenSSH は他人が読める秘密鍵を拒むので、自分だけ読めるようにする
    icacls.exe "$(wslpath -w "$dst")" /inheritance:r /grant:r "$winuser:(R)" >/dev/null
    "$ssh_add" "$(wslpath -w "$dst")"   # パスフレーズを聞かれる
  done
  "$ssh_add" -l || true
  note "Windows の ssh-agent は鍵を暗号化して保持する（再起動後も有効）。確認後、$winhome/.ssh の鍵ファイルはバックアップへ移してよい"
}

# ---------------------------------------------------------------------------
step_native() {
  is_wsl && return 0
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

  # 日本語入力: GNOME は ibus（GNOME に組み込み）、それ以外（KDE など）は fcitx5。IM=ibus|fcitx5 で指定可
  local im=${IM:-}
  if [[ -z $im ]]; then
    if rpm -q gnome-shell >/dev/null 2>&1; then im=ibus; else im=fcitx5; fi
  fi
  if [[ $im == ibus ]]; then
    pkg ibus-mozc ibus-skk skkdic
    note "設定 > キーボード > 入力ソース に「日本語 (Mozc)」と「日本語 (SKK)」を足す"
  else
    pkg fcitx5 fcitx5-mozc fcitx5-skk fcitx5-configtool fcitx5-autostart skkdic
    note "KDE: システム設定 > キーボード > 仮想キーボード で Fcitx 5、fcitx5-configtool で Mozc と SKK を足す"
  fi

  # デュアルブート（と USB SSD でほかの PC に挿すとき）: Windows と同じく RTC を現地時刻で持つ。
  # Windows 側を UTC にする方法（RealTimeIsUniversal）は、挿す PC ごとに設定が要るので採らない
  sudo timedatectl set-local-rtc 1 --adjust-system-clock
  note "RTC を現地時刻にした（timedatectl の警告は承知の上。理由は docs/fedora-plan.md）"
}

# ---------------------------------------------------------------------------
main() {
  [[ $EUID -ne 0 ]] || die "root ではなく自分のユーザーで実行する（必要な所は sudo を使う）"
  [[ -r /etc/fedora-release || -n ${SKIP_OS_CHECK:-} ]] || die "Fedora ではない"
  local steps=("$@") s
  ((${#steps[@]})) || steps=("${ALL_STEPS[@]}")
  for s in "${steps[@]}"; do
    declare -F "step_$s" >/dev/null || die "知らないステップ: $s（ステップ: ${ALL_STEPS[*]}）"
  done
  if is_wsl; then log "WSL (${WSL_DISTRO_NAME:-?}) として実行"; else log "ネイティブとして実行"; fi
  [[ ${steps[*]} == link ]] || sudo -v
  for s in "${steps[@]}"; do "step_$s"; done
  log "完了。新しい端末を開く（または exec zsh）。ネイティブは入力メソッドのために再起動する"
}

main "$@"
