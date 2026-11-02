# ========================
# Locale (English output)
# ========================
export LANG=en_US.UTF-8
unset LC_ALL
# ========================
# Editor
# ========================
export EDITOR=vim
# ========================
# History
# ========================
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt hist_ignore_dups
setopt share_history
# ~/.zshrc

# 1. Antidoteの初期化
source ${ZDOTDIR:-~}/.antidote/antidote.zsh

# 2. プラグインの静的バンドル生成
#.zsh_plugins.txt が更新されている場合のみ、再生成を実行する
zsh_plugins=${ZDOTDIR:-~}/.zsh_plugins
if [[ ! ${zsh_plugins}.zsh -nt ${zsh_plugins}.txt ]]; then
  antidote bundle <${zsh_plugins}.txt >|${zsh_plugins}.zsh
fi

# 3. 静的プラグインファイルの読み込み
source ${zsh_plugins}.zsh

# 4. Starshipの初期化
eval "$(starship init zsh)"

# 5. Zoxide (cd代替) の初期化
eval "$(zoxide init zsh)"

# 6. エイリアス定義（ls の代わりに eza を使用など）
alias ls='eza --icons'
alias ll='eza -l --icons --git'

#7 sshエージェント
source ~/.keychain/$HOST-sh
export PATH="$HOME/.local/bin:$PATH"

export BROWSER='/mnt/c/Windows/System32/rundll32.exe url.dll,FileProtocolHandler'
