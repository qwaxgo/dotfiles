-- ペインの移動とサイズ変更を Neovim（smart-splits.nvim）とつなぐ。
--
-- Ctrl+h/j/k/l（移動）と Alt+h/j/k/l（サイズ）を、WezTerm と Neovim の境目を意識せずに使う:
--   - アクティブなペインで Neovim が動いていれば、キーをそのまま Neovim に送る
--   - Neovim が自分の端に着いたら、ユーザー変数 DOTFILES_NAV で WezTerm に依頼してくる（下の handler）
--   - Neovim でなければ WezTerm がペインを動かす。その方向にペインが無いときはキーをそのまま送るので、
--     シェルの Ctrl+l（画面の消去）なども使える
--
-- smart-splits の WezTerm 連携（v2 は `wezterm cli`、v3 は別リポジトリの backend-wezterm）は使わない。
-- `wezterm cli` は WSL の中から呼ぶと WEZTERM_PANE が届かず、v3 の backend はまだ不安定なため。
-- やり取りはユーザー変数（OSC 1337 SetUserVar）だけなので、WSL・SSH の先の Neovim でも同じに動く。
-- Neovim 側: .config/nvim/lua/config/wezterm.lua
local wezterm = require('wezterm')
local act = wezterm.action

local M = {}

local DIRS = { h = 'Left', j = 'Down', k = 'Up', l = 'Right' }
local FROM_NVIM = { left = 'Left', down = 'Down', up = 'Up', right = 'Right' }

---Neovim が動いているか: Neovim 側が立てる IS_NVIM。無ければ（古い設定の Neovim など）ローカルの
---プロセス名で判断する（WSL のペインはプロセス名が wsl.exe なので、ユーザー変数だけが頼り）
local function is_nvim(pane)
   local vars = pane:get_user_vars()
   if vars.IS_NVIM == 'true' then
      return true
   elseif vars.IS_NVIM == 'false' then
      return false
   end
   local name = pane:get_foreground_process_name() or ''
   return name:match('n?vim[^/\\]*$') ~= nil
end

local function neighbor(pane, direction)
   local tab = pane:tab()
   if not tab then
      return nil
   end
   return tab:get_pane_direction(direction)
end

local function move_or_pass(key, mods, direction)
   return wezterm.action_callback(function(window, pane)
      if is_nvim(pane) then
         window:perform_action(act.SendKey({ key = key, mods = mods }), pane)
      elseif neighbor(pane, direction) then
         window:perform_action(act.ActivatePaneDirection(direction), pane)
      else
         window:perform_action(act.SendKey({ key = key, mods = mods }), pane)
      end
   end)
end

local function resize_or_pass(key, mods, direction, amount)
   return wezterm.action_callback(function(window, pane)
      local tab = pane:tab()
      if is_nvim(pane) or not tab or #tab:panes() == 1 then
         window:perform_action(act.SendKey({ key = key, mods = mods }), pane)
      else
         window:perform_action(act.AdjustPaneSize({ direction, amount }), pane)
      end
   end)
end

---@param opts {move_mods?: string, resize_mods?: string, amount?: integer}
---@return table[] keys
function M.keys(opts)
   opts = opts or {}
   local move_mods = opts.move_mods or 'CTRL'
   local resize_mods = opts.resize_mods or 'ALT'
   local amount = opts.amount or 3
   local keys = {}
   for key, direction in pairs(DIRS) do
      keys[#keys + 1] = { key = key, mods = move_mods, action = move_or_pass(key, move_mods, direction) }
      keys[#keys + 1] =
         { key = key, mods = resize_mods, action = resize_or_pass(key, resize_mods, direction, amount) }
   end
   -- Windows Terminal と同じ Alt+矢印 / Alt+Shift+矢印 も（Neovim には渡さない）
   for _, d in ipairs({ 'Left', 'Down', 'Up', 'Right' }) do
      keys[#keys + 1] = { key = d .. 'Arrow', mods = 'ALT', action = act.ActivatePaneDirection(d) }
      keys[#keys + 1] = { key = d .. 'Arrow', mods = 'ALT|SHIFT', action = act.AdjustPaneSize({ d, amount }) }
   end
   return keys
end

---Neovim からの依頼: DOTFILES_NAV = {"action":"move"|"resize","dir":"left",...,"amount":3,"n":<連番>}
---（同じ依頼を続けて送っても変化として届くように、Neovim 側が連番を付ける）
function M.setup()
   wezterm.on('user-var-changed', function(window, pane, name, value)
      if name ~= 'DOTFILES_NAV' or not window then
         return
      end
      local ok, req = pcall(wezterm.json_parse, value)
      if not ok or type(req) ~= 'table' then
         return
      end
      local direction = FROM_NVIM[req.dir or '']
      if not direction then
         return
      end
      if req.action == 'move' then
         if neighbor(pane, direction) then
            window:perform_action(act.ActivatePaneDirection(direction), pane)
         end
      elseif req.action == 'resize' then
         local tab = pane:tab()
         if tab and #tab:panes() > 1 then
            window:perform_action(act.AdjustPaneSize({ direction, tonumber(req.amount) or 3 }), pane)
         end
      end
   end)
end

M.is_nvim = is_nvim

return M
