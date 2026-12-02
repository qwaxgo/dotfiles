# SSH agent, first match wins (host only: the dev containers get the host's agent from VS Code)
#   1. WSL + wsl2-ssh-agent: the keys in the Windows ssh-agent (socket set in ~/.zshenv;
#      started here when the systemd unit is not running)
#   2. an agent that is already there (GNOME's gcr-ssh-agent, KDE, a forwarded one)
#   3. keychain (Arch, until it is retired)
if [[ -n $WSL_DISTRO_NAME && -x ~/.local/bin/wsl2-ssh-agent ]]; then
  # PowerShell 7 で（Windows PowerShell 5.1 では動かない: .local/bin/wsl2-ssh-agent-pwsh）
  [[ -S $SSH_AUTH_SOCK ]] ||
    eval "$(~/.local/bin/wsl2-ssh-agent --powershell-path="$HOME/.local/bin/wsl2-ssh-agent-pwsh")"
elif [[ -S $SSH_AUTH_SOCK ]]; then
  :
elif command -v keychain >/dev/null 2>&1; then
  # 鍵の名前は書かない: ~/.ssh で公開鍵（*.pub）と対になっている秘密鍵を全部
  eval "$(keychain --eval --quiet ~/.ssh/*.pub(N:r:t))"
fi
