#!/usr/bin/env bash
# Linux の更新の本体（直接は実行しない。入口は linux/update-home.sh と linux/update-work.sh）。
# サプライチェーン対策で、公開から 7 日経ったものだけ。自分のユーザーで:
#   ~/.dotfiles/linux/update-home.sh             # ふだん（職場は update-work.sh）
#   ~/.dotfiles/linux/update-home.sh --dry-run   # 何が変わるかだけ
#   ~/.dotfiles/linux/update-home.sh --bump      # ロックも新しくする（自宅だけ。結果はコミットして push）
#   ~/.dotfiles/linux/update-home.sh zsh nvim    # 指定したステップだけ
# ステップ（この順）: pull bump system releases zsh npm wezterm nvim
#   pull      dotfiles を git pull（--ff-only。手元に変更があれば飛ばす）
#   bump      --bump のときだけ: scripts/cooldown.lua bump all（ロックとピンを 7 日前の版に。GitHub API）
#   system    ディストロのパッケージ（dnf / apt。署名された公式のリポジトリなので待たない）
#   releases  pins/releases.json の版が入っている版と違えば入れ直す（Neovim・starship・lazygit・kanata・
#             HackGen・wsl2-ssh-agent・antidote）
#   zsh       .zsh_plugins.txt の pin をプラグインに当てる
#   npm       npm で入れたもの（codex・devcontainer CLI）を、公開から 7 日経った版に
#   wezterm   ネイティブ: COPR の WezTerm（ビルドから 7 日）とプラグイン（plugins-lock.json）
#   nvim      LazyVim のプラグインを lazy-lock.json の版に（:Lazy update は使わない）
set -euo pipefail
# shellcheck source=linux/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
require_entry update

ALL_STEPS=(pull bump system releases zsh npm wezterm nvim)
DRY=
BUMP=
steps=()
for a in "$@"; do
  case $a in
    --dry-run) DRY=1 ;;
    --bump) BUMP=1 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) steps+=("$a") ;;
  esac
done
((${#steps[@]})) || steps=("${ALL_STEPS[@]}")
[[ -z $BUMP || $DOTFILES_ENTRY == home ]] || die "職場では --bump は使えない（ロックは自宅で新しくして push する）"

run() { if [[ -n $DRY ]]; then note "（--dry-run）$*"; else "$@"; fi; }

step_pull() {
  log "pull: dotfiles"
  if [[ -n $(git -C "$DOTFILES_DIR" status --porcelain) ]]; then warn "手元に変更があるので pull しない"; return; fi
  if [[ -n $DRY ]]; then
    git -C "$DOTFILES_DIR" fetch --quiet && git -C "$DOTFILES_DIR" log --oneline 'HEAD..@{u}'
  else
    git -C "$DOTFILES_DIR" pull --ff-only --quiet || warn "pull できなかった（ブランチが分かれている？）"
  fi
}

step_bump() {
  [[ -n $BUMP ]] || return 0
  have nvim || { warn "bump: Neovim が要る"; return; }
  log "bump: ロックとピンを 7 日前の版に"
  if [[ -n $DRY ]]; then cooldown bump all --dry-run; else cooldown bump all; fi
  note "変わったファイルは git diff で見て、コミットして push（職場はそれを pull する）"
}

step_system() {
  log "system: ディストロのパッケージ（$OS）"
  case $OS in
    fedora)
      # COPR の WezTerm は step_wezterm が 7 日待ってから入れる
      if [[ -n $DRY ]]; then dnf check-upgrade --exclude=wezterm || true
      else sudo dnf upgrade -y --refresh --exclude=wezterm; fi
      ;;
    ubuntu)
      sudo apt-get update -qq
      if [[ -n $DRY ]]; then apt list --upgradable 2>/dev/null
      else sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq; fi
      ;;
    arch) run sudo pacman -Syu --noconfirm ;;
  esac
}

# 入っている版と違うものだけ（入っていないものは install.sh で入れる）
step_releases() {
  log "releases: pins/releases.json の版に"
  local t bin
  for t in neovim starship lazygit kanata wsl2-ssh-agent; do
    case $t in
      neovim) bin="$HOME/.local/bin/nvim" ;;
      *) bin="$HOME/.local/bin/$t" ;;
    esac
    [[ -x $bin && -n $(installed_pin "$t") ]] || continue
    if [[ $(installed_pin "$t") == "$(pin "$t" tag)" ]]; then note "$t $(pin "$t" tag)（そのまま）"; continue; fi
    log "$t: $(installed_pin "$t") -> $(pin "$t" tag)"
    [[ -n $DRY ]] && continue
    case $t in
      neovim) install_nvim ;;
      starship) install_starship ;;
      lazygit) install_lazygit ;;
      kanata) install_kanata && systemctl --user restart kanata.service 2>/dev/null || true ;;
      wsl2-ssh-agent) install_wsl2_ssh_agent && systemctl --user restart wsl2-ssh-agent.service 2>/dev/null || true ;;
    esac
  done
  if ! is_wsl && [[ -n $(installed_pin hackgen) && $(installed_pin hackgen) != "$(pin hackgen tag)" ]]; then
    log "HackGen: $(installed_pin hackgen) -> $(pin hackgen tag)"
    [[ -n $DRY ]] || FORCE=1 bash "$DOTFILES_DIR/linux/core/install.sh" fonts
  fi
  if [[ -d $HOME/.antidote/.git ]]; then
    [[ -n $DRY ]] && note "antidote $(pin antidote tag)" || install_antidote
  fi
}

step_zsh() {
  log "zsh: プラグインを .zsh_plugins.txt の pin に"
  [[ -n $DRY ]] && { grep '^preset:' "$DOTFILES_DIR/.zsh_plugins.txt"; return; }
  apply_zsh_pins
  note "新しい端末で静的バンドル（~/.zsh_plugins.zsh）が作り直される"
}

step_npm() {
  have npm || return 0
  local pkgs=() p
  for p in @openai/codex @devcontainers/cli; do
    npm ls -g --depth=0 "$p" >/dev/null 2>&1 && pkgs+=("$p@latest")
  done
  ((${#pkgs[@]})) || return 0
  log "npm: ${pkgs[*]}（公開から $COOLDOWN_DAYS 日経った版）"
  run npm_aged_install "${pkgs[@]}"
}

step_wezterm() {
  is_wsl && return 0
  if [[ $OS == fedora ]] && rpm -q wezterm >/dev/null 2>&1; then
    local evr cur
    evr=$(wezterm_aged_evr)
    cur=$(rpm -q --qf '%{evr}' wezterm)
    if [[ -n $evr && $evr != "$cur" ]]; then
      log "wezterm: $cur -> $evr（ビルドから $COOLDOWN_DAYS 日）"
      run sudo dnf install -y "wezterm-$evr"
    else
      note "wezterm $cur（そのまま）"
    fi
  fi
  have nvim || return 0
  log "wezterm: プラグインを plugins-lock.json の版に"
  if [[ -n $DRY ]]; then cooldown status; else cooldown apply-wezterm; fi
}


step_nvim() {
  lazyvim_allowed && have nvim || return 0
  log "nvim: プラグインを lazy-lock.json の版に"
  run nvim --headless "+Lazy! restore" +qa || warn "Lazy restore が失敗した: nvim を開いて :Lazy で確かめる"
  # ロックを新しくしたら、素の Neovim・VS Code 用のキーも作り直す（分類していないキーがあると失敗して知らせる）
  if [[ -n $BUMP ]]; then run bash "$DOTFILES_DIR/scripts/genkeys.sh" || warn "キーの作り直しに失敗した: scripts/genkeys.sh"; fi
}

for s in "${steps[@]}"; do
  declare -F "step_$s" >/dev/null || die "知らないステップ: $s（ステップ: ${ALL_STEPS[*]}）"
done
for s in "${steps[@]}"; do "step_$s"; done
log "終わり"
