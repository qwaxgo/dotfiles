# linux/core/install.sh と linux/core/update.sh が読む共通の関数（bash）。単独では実行しない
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
      # 推奨（Recommends）は入れない: 一覧に無いものが入る（python3-pynvim が apt の古い neovim を連れてくるなど）
      ((${#ok[@]})) && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends "${ok[@]}"
      ;;
    arch) sudo pacman -S --needed --noconfirm "$@" ;;
    *) die "このディストリビューション（$OS）は知らない: $* を手で入れる" ;;
  esac
}

# ---------------------------------------------------------------- 自宅 / 職場（~/.config/dotfiles/profile.json）
# { "profile": "work", "allow": ["kanata", ...] }。Windows の setup-*.ps1 と WezTerm も同じファイルを読む
# 自宅 / 職場と、職場で使ってよいもの（allow）。WSL で Linux 側に profile.json が無ければ、Windows 側
# （windows/setup-*.ps1 が書く %USERPROFILE%\.config\dotfiles\profile.json）を読む。
# 許可の答えはこの PC の中だけ（リポジトリには入れない）。
# jq が入る前（step_base の初め）にも読めるよう、grep で読む（ConvertTo-Json の複数行の JSON も）
# WSL: Windows のユーザーのフォルダ（/mnt/c/Users/...）。読めなければ何も出さない
_WIN_HOME=
win_home() {
  if [[ -z $_WIN_HOME ]]; then
    _WIN_HOME=none
    if is_wsl && have cmd.exe && have wslpath; then
      local up
      up=$(cd /mnt/c 2>/dev/null && cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')
      [[ -n $up && $up != *%* ]] && _WIN_HOME=$(wslpath "$up")
    fi
  fi
  [[ $_WIN_HOME != none ]] && echo "$_WIN_HOME"
}
_PROFILE_FILE=
profile_file() {
  if [[ -z $_PROFILE_FILE ]]; then
    _PROFILE_FILE=none
    local wh
    if [[ -r $PROFILE_JSON ]]; then
      _PROFILE_FILE=$PROFILE_JSON
    elif wh=$(win_home) && [[ -r $wh/.config/dotfiles/profile.json ]]; then
      _PROFILE_FILE=$wh/.config/dotfiles/profile.json
    fi
  fi
  [[ $_PROFILE_FILE != none ]] && echo "$_PROFILE_FILE"
}
_profile_flat() { local f; f=$(profile_file) && tr -d '\r\n' < "$f"; }
# profile.json が無いときは入口のプロファイル（職場の入口で「自宅＝全部許可」にならないように）
profile_name() {
  local flat
  if ! flat=$(_profile_flat); then echo "${DOTFILES_ENTRY:-home}"; return; fi
  if grep -qE '"profile"[[:space:]]*:[[:space:]]*"work"' <<<"$flat"; then echo work; else echo home; fi
}

# ---------------------------------------------------------------- 入口（install-home.sh / install-work.sh など）
# 入口を職場と自宅で分けている（取り違えの事故を防ぐ）。本体（linux/core/*.sh）は入口からしか動かない。
# 入口ごとにパッケージの一覧（linux/packages-<home|work>.sh）を読み、profile.json と食い違ったら止まる
require_entry() {
  local kind=$1 saved
  case ${DOTFILES_ENTRY:-} in
    home|work) ;;
    *) die "直接は実行しない: linux/${kind}-home.sh（自宅）か linux/${kind}-work.sh（職場）から" ;;
  esac
  if _profile_flat >/dev/null 2>&1; then
    saved=$(profile_name)
    [[ $saved == "$DOTFILES_ENTRY" ]] ||
      die "このマシンは「$saved」として設定してある（$(profile_file)）。linux/${kind}-$saved.sh を使う。本当に切り替えるときだけ、そのファイルを消してから"
  elif [[ $kind == update ]]; then
    die "まだセットアップしていない（profile.json が無い）: 先に linux/install-$DOTFILES_ENTRY.sh"
  fi
  # shellcheck source=/dev/null
  . "$DOTFILES_DIR/linux/packages-$DOTFILES_ENTRY.sh"
  if [[ $DOTFILES_ENTRY == work && ${WORK_OS:-} != "$OS" ]]; then
    die "職場は ${WORK_OS:-ubuntu} だけ（linux/packages-work.sh）。このマシンは $OS"
  fi
}

# パッケージの一覧（PKG_<用途>_<OS>、無ければ PKG_<用途>）を入れる
pkg_from() {
  local v="PKG_${1}_${OS}"
  declare -p "$v" >/dev/null 2>&1 || v="PKG_$1"
  declare -p "$v" >/dev/null 2>&1 || return 0
  local -n _list="$v"
  ((${#_list[@]})) && pkg "${_list[@]}"
  return 0
}

# 自宅の入口: profile.json が無ければ home と書く（あとで職場の入口を間違えて実行しても止まるように）
save_home_profile() {
  [[ $DOTFILES_ENTRY == home ]] || return 0
  _profile_flat >/dev/null 2>&1 && return 0
  mkdir -p "$(dirname "$PROFILE_JSON")"
  printf '{\n  "profile": "home",\n  "allow": []\n}\n' > "$PROFILE_JSON"
  _PROFILE_FILE=$PROFILE_JSON
  note "自宅（$PROFILE_JSON）"
}
# Neovim は本体（nvim）の許可で入れ、LazyVim（lazyvim）の許可が無ければプラグインなしの設定
nvim_allowed() { allowed nvim; }
lazyvim_allowed() { allowed nvim && allowed lazyvim; }
# 目印のファイル（~/.config/dotfiles/<名前>）。$2 が 1 なら置く、0 なら消す。Neovim の設定が読む
set_marker() {
  if [[ $2 == 1 ]]; then mkdir -p "$HOME/.config/dotfiles"; : > "$HOME/.config/dotfiles/$1"
  else rm -f "$HOME/.config/dotfiles/$1"; fi
}
# LazyVim を使わないときの smart-splits（Neovim の標準のパッケージの場所に、決めた commit）
install_smart_splits_pack() {
  local commit=ac11b8ed1efe7cca7bb3eae9c588163c926c6894   # .config/nvim/lua/plugins/smart-splits.lua と同じ
  local dir="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/pack/dotfiles/start/smart-splits.nvim"
  [[ -d $dir ]] || git clone --quiet --no-checkout https://github.com/mrjones2014/smart-splits.nvim.git "$dir" ||
    { warn "smart-splits.nvim を取れなかった"; return 0; }
  git -C "$dir" -c advice.detachedHead=false checkout --quiet "$commit" || warn "smart-splits.nvim を $commit にできなかった"
}
# Nerd Font のどちらか: HackGen（font）か、代わりの CaskaydiaCove（nerdfont。Windows の winget で入れ、端末は Windows 側）
nerd_font_allowed() { allowed font || allowed nerdfont; }
allowed() {
  [[ $(profile_name) == work ]] || return 0
  _profile_flat | grep -oE '"allow"[[:space:]]*:[[:space:]]*\[[^]]*\]' | grep -qE "\"$1\""
}

# 職場: 許可（allow）の表を 1 つずつ聞いて Linux 側の profile.json に書く（allow.json の順。Enter は今のまま）。
# 職場の入口（install-work.sh）だけ。WSL で Windows 側が職場なら、その答えを使う（二度は聞かない）
allow_wizard() {
  local cur=() name label ans yes out=()
  [[ ${DOTFILES_ENTRY:-} == work ]] || return 0
  [[ -t 0 && -z ${DOTFILES_NO_WIZARD:-} ]] || return 0
  local f; f=$(profile_file)
  if [[ -n $f && $f != "$PROFILE_JSON" ]]; then
    note "職場（Windows 側の $f の allow を使う。変えるときは Windows で windows/setup-work.ps1 -Only profile）"
    return 0
  fi
  have jq || pkg jq
  for name in $(jq -r '.items[].name' "$DOTFILES_DIR/allow.json"); do allowed "$name" && cur+=("$name"); done
  echo
  printf '\033[1;36m  職場で許可が出たもの（申請の結果）を答える。y = 許可あり / n = 無し / Enter = 今のまま\033[0m\n'
  while IFS=$'\t' read -r name label <&3; do
    yes=0; [[ " ${cur[*]} " == *" $name "* ]] && yes=1
    while true; do
      read -r -p "$(printf '  %-10s %s [%s] ' "$name" "$label" "$( ((yes)) && echo Y/n || echo y/N)")" ans
      case ${ans,,} in
        '') break ;;
        y|yes) yes=1; break ;;
        n|no) yes=0; break ;;
      esac
    done
    ((yes)) && out+=("$name")
  done 3< <(jq -r '.items[] | [.name, .label] | @tsv' "$DOTFILES_DIR/allow.json")
  # 表に無い名前（手で書いたもの）は残す
  if [[ -r $PROFILE_JSON ]]; then
    local known; known=$(jq -r '.items[].name' "$DOTFILES_DIR/allow.json")
    for name in $(jq -r '.allow[]?' "$PROFILE_JSON" 2>/dev/null); do grep -qx "$name" <<<"$known" || out+=("$name"); done
  fi
  mkdir -p "$(dirname "$PROFILE_JSON")"
  if ((${#out[@]})); then
    printf '%s\n' "${out[@]}" | jq -R . | jq -s '{profile: "work", allow: .}' > "$PROFILE_JSON"
  else
    jq -n '{profile: "work", allow: []}' > "$PROFILE_JSON"
  fi
  _PROFILE_FILE=$PROFILE_JSON
  note "職場（使ってよいもの: ${out[*]:-なし}）→ $PROFILE_JSON"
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
  mkdir -p "$HOME/.local/bin"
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
  mkdir -p "$HOME/.local/bin"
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
  mkdir -p "$HOME/.local/bin"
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
  printf '# 公開から 7 日経った版だけ（npm 11.10 から。dotfiles の linux/core/install.sh が書いた）\nmin-release-age=%s\n' "$COOLDOWN_DAYS" >> "$rc"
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

# WezTerm（ネイティブの Ubuntu）: 作者の apt リポジトリ（apt.fury.io/wez）の wezterm-nightly。版の頭が
# ビルド日（YYYYMMDD-HHMMSS-<commit>）なので、その日付が 7 日以上前の版のうち、いちばん新しいものを出す
WEZTERM_APT_KEYRING=/usr/share/keyrings/wezterm-fury.gpg
WEZTERM_APT_LIST=/etc/apt/sources.list.d/wezterm.list
wezterm_aged_deb() {
  local limit
  limit=$(date -d "$COOLDOWN_DAYS days ago" +%Y%m%d)
  apt-cache madison wezterm-nightly 2>/dev/null | awk -F'|' '{gsub(/ /, "", $2); print $2}' \
    | awk -v l="$limit" '{d = $0; sub(/^[0-9]+:/, "", d); d = substr(d, 1, 8)} d ~ /^[0-9]+$/ && length(d) == 8 && d <= l' \
    | sort -r | head -1
}

# nvim -l scripts/cooldown.lua ...
cooldown() { (cd "$DOTFILES_DIR" && nvim -l scripts/cooldown.lua "$@"); }
