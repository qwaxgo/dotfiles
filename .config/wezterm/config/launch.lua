-- もとは KevinSilvester/wezterm-config の config/launch.lua（MIT）。dotfiles の環境に合わせて書き換え。
-- 起動ランチャー（Leader+l や新規タブボタンの右クリック）に出すもの。WSL と SSH は config/domains.lua。
local platform = require('utils.platform')

local function exists(path)
   local f = io.open(path, 'r')
   if f then
      f:close()
      return true
   end
   return false
end

---@type Config
local options = {
   default_prog = nil,
   launch_menu = {},
}

if platform.is_win then
   options.default_prog = { 'pwsh.exe', '-NoLogo' }
   options.launch_menu = {
      { label = 'PowerShell 7', args = { 'pwsh.exe', '-NoLogo' } },
      { label = 'PowerShell 7 (no profile)', args = { 'pwsh.exe', '-NoLogo', '-NoProfile' } },
      { label = 'Windows PowerShell 5.1', args = { 'powershell.exe', '-NoLogo' } },
      { label = 'Command Prompt', args = { 'cmd.exe' } },
   }
   local git_bash = (os.getenv('ProgramFiles') or 'C:\\Program Files') .. '\\Git\\bin\\bash.exe'
   if exists(git_bash) then
      table.insert(options.launch_menu, { label = 'Git Bash', args = { git_bash, '-l' } })
   end
else
   -- Linux はログインシェル（zsh）が既定。ほかを使いたいときのためだけ
   options.launch_menu = {
      { label = 'zsh', args = { 'zsh', '-l' } },
      { label = 'bash', args = { 'bash', '-l' } },
   }
end

return options
