# ~/.zshrc — Arch / Fedora (WSL and native) and the dev containers share this file.
# The containers (ODM-Poser's .devcontainer/setup_zsh.sh) copy only this file and .zsh_plugins.txt,
# and drop every line that names the old agent tool or the Windows C: drive. So: nothing host-only
# here (that goes in ~/.config/zsh/*.zsh or ~/.zshrc.local), and every tool is checked before use.

# ========================
# Locale (English output in the terminal; the system itself is Japanese)
# ========================
export LANG=en_US.UTF-8
unset LC_ALL

# ========================
# Editor: LazyVim (Neovim) where it is installed, vim otherwise (the containers)
# ========================
if command -v nvim >/dev/null 2>&1; then
  export EDITOR=nvim VISUAL=nvim
else
  export EDITOR=vim VISUAL=vim
fi

# ========================
# History
# ========================
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt hist_ignore_dups
setopt share_history

export PATH="$HOME/.local/bin:$PATH"

# Line editing: Emacs keys (Ctrl+A/E, Ctrl+K/U/W, Ctrl+Y, Ctrl+R), the same as bash and windows/profile.ps1.
# Set before the plugins bind their keys (zsh would pick vi keys from EDITOR=nvim otherwise)
bindkey -e

# 1. Antidote（プラグインマネージャ）
if [[ -r ${ZDOTDIR:-~}/.antidote/antidote.zsh ]]; then
  source ${ZDOTDIR:-~}/.antidote/antidote.zsh
  # 2. プラグインの静的バンドル：.zsh_plugins.txt が更新されたときだけ作り直す
  zsh_plugins=${ZDOTDIR:-~}/.zsh_plugins
  if [[ ! ${zsh_plugins}.zsh -nt ${zsh_plugins}.txt ]]; then
    antidote bundle <${zsh_plugins}.txt >|${zsh_plugins}.zsh
  fi
  # 3. 静的プラグインファイルの読み込み
  source ${zsh_plugins}.zsh
else
  autoload -U compinit && compinit
fi

# Up/Down: history entries that contain what is typed so far (zsh-history-substring-search;
# plain previous/next when nothing is typed). windows/profile.ps1 does the same
if (( $+widgets[history-substring-search-up] )); then
  bindkey '^[[A' history-substring-search-up
  bindkey '^[OA' history-substring-search-up
  bindkey '^[[B' history-substring-search-down
  bindkey '^[OB' history-substring-search-down
fi

# Without a Nerd Font (a work PC without the font allow; linux/core/install.sh writes the marker): no icons.
# Starship uses a plain copy of starship.toml plus its no-nerd-font preset, rebuilt when starship.toml changes
_icons=auto
if [[ -e ~/.config/dotfiles/no-nerd-font ]]; then
  _icons=never
  if command -v starship >/dev/null 2>&1 && [[ -r ~/.config/starship.toml ]]; then
    _plain=~/.config/dotfiles/starship-plain.toml
    if [[ ! $_plain -nt ~/.config/starship.toml ]]; then
      { sed -E 's/^([a-z_]+) = .*# nerd-font: (.*)$/\1 = \2/' ~/.config/starship.toml
        starship preset no-nerd-font | grep -v '^"\$schema"'
      } >| $_plain
    fi
    export STARSHIP_CONFIG=$_plain
    unset _plain
  fi
fi

# 4. Starship
command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

# 5. Zoxide (cd代替)
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"

# 6. ls の代わりに eza（--icons は値付きで。素の --icons は次の引数を食べる）
if command -v eza >/dev/null 2>&1; then
  alias ls="eza --icons=$_icons"
  alias ll="eza -l --icons=$_icons --git"
fi
unset _icons

# 7. ホストだけの設定（SSH エージェント、WSL のブラウザなど）。コンテナには入らない
for _f in ~/.config/zsh/*.zsh(N); do source "$_f"; done
unset _f
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local
