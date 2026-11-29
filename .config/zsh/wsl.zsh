# WSL only: open links in the Windows browser
[[ -n $WSL_DISTRO_NAME ]] || return 0
export BROWSER='/mnt/c/Windows/System32/rundll32.exe url.dll,FileProtocolHandler'
