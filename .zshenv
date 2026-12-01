# ~/.zshenv — read by every zsh, also the non-interactive ones (VS Code's WSL server).
# WSL: SSH keys live in the Windows ssh-agent; wsl2-ssh-agent (systemd user unit, fedora/install.sh
# step "wsl") relays them to this socket. VS Code forwards it into the dev containers; devc
# (.local/bin/devc) mounts its folder into them.
if [[ -n $WSL_DISTRO_NAME ]]; then
  _sock=${XDG_RUNTIME_DIR:-/run/user/$UID}/wsl2-ssh-agent/agent.sock
  [[ -S $_sock ]] && export SSH_AUTH_SOCK=$_sock
  unset _sock
fi
