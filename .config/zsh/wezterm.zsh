# 端末との連携（WezTerm と Windows Terminal）。.zshrc から読まれる（ホストだけ。コンテナには入らない）
#
#   OSC 7    いまのフォルダを端末に知らせる（新しいペイン・タブが同じフォルダで開く、ステータスバーの表示）
#   OSC 133  プロンプトとコマンドの出力の境目（WezTerm の Ctrl+Shift+↑/↓、Windows Terminal のマーク）
#   DOTFILES_CMD  WezTerm だけ: 終わったコマンドと秒数・終了コード（長いコマンドが終わったら通知。
#                 .config/wezterm/glue/notify.lua）
#
# WSL の中でも WezTerm が渡す TERM_PROGRAM・WEZTERM_PANE が届く（WSLENV。.config/wezterm/config/general.lua）
[[ -o interactive ]] || return 0

typeset -g _dotfiles_term=
if [[ $TERM_PROGRAM == WezTerm || -n $WEZTERM_PANE ]]; then
  _dotfiles_term=wezterm
elif [[ -n $WT_SESSION ]]; then
  _dotfiles_term=wt
fi
[[ -n $_dotfiles_term ]] || return 0

autoload -Uz add-zsh-hook

_dotfiles_osc7() {
  # % と空白だけ符号化する（日本語などはそのままで WezTerm が読める）。
  # WSL のパスは WezTerm の WSL ドメインが Windows 側に読み替える
  local url=${PWD//\%/%25}
  printf '\e]7;file://%s%s\e\\' "$HOST" "${url// /%20}"
}

typeset -g _dotfiles_cmd= _dotfiles_cmd_start=

_dotfiles_preexec() {
  _dotfiles_cmd=$1
  _dotfiles_cmd_start=$EPOCHREALTIME
  printf '\e]133;C\a'
}

_dotfiles_precmd() {
  local st=$?
  if [[ -n $_dotfiles_cmd_start ]]; then
    printf '\e]133;D;%s\a' "$st"
    if [[ $_dotfiles_term == wezterm ]]; then
      local secs=$(( ${EPOCHREALTIME%.*} - ${_dotfiles_cmd_start%.*} ))
      # JSON に入れるので " と \ と制御文字を外す（表示用なので崩れてもよい）
      local cmd=${${_dotfiles_cmd//[\"\\]/}//[[:cntrl:]]/ }
      local json="{\"cmd\":\"${cmd[1,200]}\",\"status\":$st,\"secs\":$secs}"
      printf '\e]1337;SetUserVar=%s=%s\a' DOTFILES_CMD "$(printf '%s' "$json" | base64 | tr -d '\n')"
    fi
  fi
  _dotfiles_cmd= _dotfiles_cmd_start=
  _dotfiles_osc7
}

zmodload zsh/datetime 2>/dev/null
add-zsh-hook preexec _dotfiles_preexec
# 終了コードを starship より先に読むため、precmd は先頭に入れる
precmd_functions=(_dotfiles_precmd ${precmd_functions:#_dotfiles_precmd})

# プロンプトの始まりと終わり（starship の PROMPT を包む。starship が無いときも同じ）
if [[ $PROMPT != *'133;A'* ]]; then
  PROMPT=$'%{\e]133;A\a%}'$PROMPT$'%{\e]133;B\a%}'
fi
