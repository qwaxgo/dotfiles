# linux/install.sh と linux/update.sh が読む共通の関数（bash）。単独では実行しない
# shellcheck shell=bash

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PINS="$DOTFILES_DIR/pins/releases.json"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles"
PROFILE_JSON="$HOME/.config/dotfiles/profile.json"
COOLDOWN_DAYS=7
export PATH="$HOME/.local/bin:$PATH"

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
note() { printf '\033[1;32m  ->\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

# WSL の上のコンテナ（docker run fedora など）はカーネル名に microsoft が付くが、WSL としては扱わない
in_container() { [[ -f /.dockerenv || -f /run/.containerenv ]]; }
is_wsl() {
  [[ -n ${WSL_DISTRO_NAME:-} ]] && return 0
  ! in_container && grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null
}
has_systemd() { [[ -d /run/systemd/system ]]; }

# fedora / ubuntu（debian 系も）/ arch
os_id() {
  local id like
  id=$(. /etc/os-release 2>/dev/null && echo "${ID:-}")
  like=$(. /etc/os-release 2>/dev/null && echo "${ID_LIKE:-}")
  case "$id $like" in
    *fedora*) echo fedora ;;
    *ubuntu*|*debian*) echo ubuntu ;;
    *arch*) echo arch ;;
    *) echo unknown ;;
  esac
}
OS=$(os_id)

is_cosmic() { [[ ${XDG_CURRENT_DESKTOP:-} == *COSMIC* ]] || rpm -q cosmic-session >/dev/null 2>&1; }

# パッケージを入れる。このリリースに無いものは飛ばす（必須のものは後で have で確かめる）
APT_UPDATED=
pkg() {
  case $OS in
    fedora) sudo dnf install -y --skip-unavailable "$@" ;;
    ubuntu)
      [[ -n $APT_UPDATED ]] || { sudo apt-get update -qq; APT_UPDATED=1; }
      local p ok=()
      for p in "$@"; do
        if apt-cache show "$p" >/dev/null 2>&1; then ok+=("$p"); else note "apt に無いので飛ばす: $p"; fi
      done
      ((${#ok[@]})) && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${ok[@]}"
      ;;
    arch) sudo pacman -S --needed --noconfirm "$@" ;;
    *) die "このディストリビューション（$OS）は知らない: $* を手で入れる" ;;
  esac
}

# ---------------------------------------------------------------- 自宅 / 職場（~/.config/dotfiles/profile.json）
# { "profile": "work", "allow": ["kanata", ...] }。Windows の setup.ps1 と WezTerm も同じファイルを読む
profile_name() { [[ -r $PROFILE_JSON ]] && jq -r '.profile // "home"' "$PROFILE_JSON" 2>/dev/null || echo home; }
allowed() {
  [[ $(profile_name) == work ]] || return 0
  jq -e --arg n "$1" '(.allow // []) | index($n)' "$PROFILE_JSON" >/dev/null 2>&1
}

# ---------------------------------------------------------------- ピン（pins/releases.json）
pin() { jq -r --arg t "$1" --arg f "$2" '.tools[$t][$f] // empty' "$PINS"; }
pin_asset_field() { jq -r --arg t "$1" --arg a "$2" --arg f "$3" '.tools[$t].assets[$a][$f] // empty' "$PINS"; }

# pin_fetch <tool> <asset> <出力フォルダ>: 落として sha256 を確かめ、ファイルのパスを出す
pin_fetch() {
  local tool=$1 asset=$2 out=$3 url sha name file got
  url=$(pin_asset_field "$tool" "$asset" url)
  sha=$(pin_asset_field "$tool" "$asset" sha256)
  name=$(pin_asset_field "$tool" "$asset" name)
  [[ -n $url && -n $sha ]] || die "pins/releases.json に $tool の $asset が無い"
  mkdir -p "$out"
  file="$out/$name"
  curl -fsSL -o "$file" "$url" || die "取得できない: $url"
  got=$(sha256sum "$file" | cut -d' ' -f1)
  if [[ $got != "$sha" ]]; then
    rm -f "$file"
    die "$name の sha256 が違う（$got、ピンは $sha）"
  fi
  note "$name（$(pin "$tool" tag)、sha256 一致）" >&2
  echo "$file"
}

# 入れた版の記録（update.sh がピンと比べる）
installed_pin() { [[ -r $STATE_DIR/installed.json ]] && jq -r --arg t "$1" '.[$t] // empty' "$STATE_DIR/installed.json"; }
set_installed_pin() {
  mkdir -p "$STATE_DIR"
  local f="$STATE_DIR/installed.json" tmp
  [[ -s $f ]] || echo '{}' > "$f"
  tmp=$(mktemp)
  jq --arg t "$1" --arg v "$2" '.[$t] = $v' "$f" > "$tmp" && mv "$tmp" "$f"
}

# ---------------------------------------------------------------- GitHub のリリースから入れるもの
# install_nvim / install_starship / install_lazygit / install_kanata / install_wsl2_ssh_agent:
# 版が記録と同じなら何もしない（FORCE=1 で入れ直す）
release_up_to_date() {
  local tool=$1 bin=$2
  [[ -z ${FORCE:-} && -x $bin && $(installed_pin "$tool") == "$(pin "$tool" tag)" ]]
}

install_nvim() {
  local dest="$HOME/.local/opt/nvim" tmp f
  if release_up_to_date neovim "$HOME/.local/bin/nvim"; then note "Neovim $(pin neovim tag)（入っている）"; return; fi
  tmp=$(mktemp -d)
  f=$(pin_fetch neovim linux-x64 "$tmp")
  rm -rf "$dest.new" && mkdir -p "$dest.new"
  tar -xzf "$f" -C "$dest.new" --strip-components=1
  rm -rf "$dest" && mv "$dest.new" "$dest"
  mkdir -p "$HOME/.local/bin"
  ln -sfn "$dest/bin/nvim" "$HOME/.local/bin/nvim"
  rm -rf "$tmp"
  set_installed_pin neovim "$(pin neovim tag)"
}

install_starship() {
  local tmp f
  if release_up_to_date starship "$HOME/.local/bin/starship"; then note "starship $(pin starship tag)（入っている）"; return; fi
  tmp=$(mktemp -d)
  f=$(pin_fetch starship linux-x64 "$tmp")
  tar -xzf "$f" -C "$tmp" starship
  install -m 755 "$tmp/starship" "$HOME/.local/bin/starship"
  rm -rf "$tmp"
  set_installed_pin starship "$(pin starship tag)"
}

install_lazygit() {
  local tmp f
  if release_up_to_date lazygit "$HOME/.local/bin/lazygit"; then note "lazygit $(pin lazygit tag)（入っている）"; return; fi
  tmp=$(mktemp -d)
  f=$(pin_fetch lazygit linux-x64 "$tmp")
  tar -xzf "$f" -C "$tmp" lazygit
  install -m 755 "$tmp/lazygit" "$HOME/.local/bin/lazygit"
  rm -rf "$tmp"
  set_installed_pin lazygit "$(pin lazygit tag)"
}

install_kanata() {
  local tmp f
  if release_up_to_date kanata "$HOME/.local/bin/kanata"; then note "kanata $(pin kanata tag)（入っている）"; return; fi
  tmp=$(mktemp -d)
  f=$(pin_fetch kanata linux-x64 "$tmp")
  # cmd_allowed（設定からコマンドを実行できる版）は使わない
  unzip -q -o "$f" kanata_linux_x64 -d "$tmp"
  install -m 755 "$tmp/kanata_linux_x64" "$HOME/.local/bin/kanata"
  rm -rf "$tmp"
  set_installed_pin kanata "$(pin kanata tag)"
}

install_wsl2_ssh_agent() {
  local tmp f bin="$HOME/.local/bin/wsl2-ssh-agent"
  if release_up_to_date wsl2-ssh-agent "$bin"; then note "wsl2-ssh-agent $(pin wsl2-ssh-agent tag)（入っている）"; return 1; fi
  tmp=$(mktemp -d)
  f=$(pin_fetch wsl2-ssh-agent linux-x64 "$tmp")
  install -m 755 "$f" "$bin"
  rm -rf "$tmp"
  set_installed_pin wsl2-ssh-agent "$(pin wsl2-ssh-agent tag)"
}

# antidote を固定のタグに（.zsh_plugins.txt の preset:… pin:… も、ここで clone 済みのものを合わせる）
install_antidote() {
  local tag dir="$HOME/.antidote"
  tag=$(pin antidote tag)
  if [[ -d $dir/.git ]]; then
    if [[ $(git -C "$dir" describe --tags --exact-match 2>/dev/null) != "$tag" ]]; then
      git -C "$dir" fetch --quiet --depth=1 origin "refs/tags/$tag:refs/tags/$tag"
      git -C "$dir" -c advice.detachedHead=false checkout --quiet "$tag"
    fi
  else
    git clone --quiet --depth=1 --branch "$tag" https://github.com/mattmc3/antidote.git "$dir"
  fi
  note "antidote $tag"
}

# .zsh_plugins.txt の preset:<repo> pin:<sha> を、clone 済みのプラグインに当てる（antidote は clone の時しか
# pin を見ないため）。作り直させるため静的バンドルも消す
apply_zsh_pins() {
  [[ -r $HOME/.antidote/antidote.zsh ]] || return 0
  local repo sha dir
  while read -r repo sha; do
    dir=$(zsh -c "source ~/.antidote/antidote.zsh && antidote path $repo" 2>/dev/null) || continue
    [[ -d $dir/.git ]] || continue
    if [[ $(git -C "$dir" rev-parse HEAD) != "$sha" ]]; then
      git -C "$dir" fetch --quiet origin "$sha" 2>/dev/null || git -C "$dir" fetch --quiet origin
      git -C "$dir" -c advice.detachedHead=false checkout --quiet "$sha" && note "zsh: $repo -> ${sha:0:9}"
    fi
  done < <(sed -nE 's/^preset:([^ ]+) pin:([0-9a-f]+).*/\1 \2/p' "$DOTFILES_DIR/.zsh_plugins.txt")
  rm -f "$HOME/.zsh_plugins.zsh"
}

# npm: 公開から 7 日経った版だけ（--before。npm 11.10 からは ~/.npmrc の min-release-age も効く）
npm_aged_install() {
  local before
  before=$(date -u -d "$COOLDOWN_DAYS days ago" +%Y-%m-%dT%H:%M:%SZ)
  [[ $(npm config get prefix) == "$HOME/.local" ]] || npm config set prefix "$HOME/.local"
  npm install -g --before="$before" "$@"
}

npmrc_cooldown() {
  local rc="$HOME/.npmrc"
  grep -q '^min-release-age=' "$rc" 2>/dev/null && return 0
  printf '# 公開から 7 日経った版だけ（npm 11.10 から。dotfiles の linux/install.sh が書いた）\nmin-release-age=%s\n' "$COOLDOWN_DAYS" >> "$rc"
  note "~/.npmrc: min-release-age=$COOLDOWN_DAYS"
}

# WezTerm（ネイティブの Fedora）: 作者の COPR の nightly。COPR は Fedora の公式より審査が無いので、
# ビルドから 7 日経った版だけ入れる（RPM の buildtime で選ぶ）。いちばん新しいものの版を出す
WEZTERM_COPR=wezfurlong/wezterm-nightly
wezterm_aged_evr() {
  local limit
  limit=$(date -d "$COOLDOWN_DAYS days ago" +%s)
  dnf repoquery --quiet --available --repo="copr:copr.fedorainfracloud.org:${WEZTERM_COPR//\//:}" \
      --queryformat '%{buildtime} %{evr}\n' wezterm 2>/dev/null \
    | awk -v l="$limit" '$1 <= l' | sort -n | tail -1 | cut -d' ' -f2
}

# nvim -l scripts/cooldown.lua ...
cooldown() { (cd "$DOTFILES_DIR" && nvim -l scripts/cooldown.lua "$@"); }
