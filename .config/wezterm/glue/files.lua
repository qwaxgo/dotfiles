-- ペインの作業フォルダを、OS のファイルマネージャ（エクスプローラー / COSMIC Files など）で開く。
-- WSL のペインは \\wsl.localhost\<ディストロ>\... に直して、Windows のエクスプローラーで開く
-- （エクスプローラーで開けば、PowerToys の Peek・File Locksmith・PowerRename もそのまま使える）。
-- 作業フォルダはシェルが OSC 7 で知らせる（zsh: .config/zsh/wezterm.zsh、PowerShell: プロファイル）。
local wezterm = require('wezterm')
local platform = require('utils.platform')

local M = {}

---ペインの作業フォルダを、この OS で開けるパスにする
---@return string|nil
function M.local_path(pane)
   local url = pane:get_current_working_dir()
   if not url then
      return nil
   end
   local path = type(url) == 'userdata' and url.file_path or tostring(url):gsub('^file://[^/]*', '')
   if not path or path == '' then
      return nil
   end
   local domain = pane:get_domain_name() or ''
   local distro = domain:match('^WSL:(.+)$')
   if platform.is_win and distro then
      return '\\\\wsl.localhost\\' .. distro .. path:gsub('/', '\\')
   end
   if platform.is_win then
      -- file:///C:/Users/... -> C:\Users\...
      path = path:gsub('^/(%a:)', '%1'):gsub('/', '\\')
   end
   return path
end

function M.open_cwd_action()
   return wezterm.action_callback(function(window, pane)
      local path = M.local_path(pane)
      if not path then
         wezterm.emit('mosaic-notify', window, pane, '作業フォルダが分からない（シェルが OSC 7 を出していない）', { seconds = 4 })
         return
      end
      if platform.is_win then
         wezterm.background_child_process({ 'explorer.exe', path })
      else
         wezterm.background_child_process({ 'xdg-open', path })
      end
   end)
end

return M
