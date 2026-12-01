-- もとは KevinSilvester/wezterm-config の events/gui-startup.lua（MIT）。dotfiles: harbor が前回の
-- ワークスペースを戻したときは窓を増やさず、何も無いときだけ開く。どちらでも最大化する。
-- plugins/init.lua（harbor の gui-startup）より後に登録すること（wezterm.lua の順番）。
local wezterm = require('wezterm')
local mux = wezterm.mux

local M = {}

M.setup = function()
   wezterm.on('gui-startup', function(cmd)
      if #mux.all_windows() == 0 or (cmd and cmd.args) then
         mux.spawn_window(cmd or {})
      end
      for _, window in ipairs(mux.all_windows()) do
         local gui = window:gui_window()
         if gui then
            gui:maximize()
         end
      end
   end)
end

return M
