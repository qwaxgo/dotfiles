-- 通知まわり:
--   - 長いコマンドが終わったとき、WezTerm が前面に無ければ OS の通知（Windows のトースト / COSMIC の通知）
--     シェルがユーザー変数 DOTFILES_CMD = {"cmd":..., "status":..., "secs":...} を送る
--     （zsh: .config/zsh/wezterm.zsh、PowerShell: windows/powershell/profile.ps1）
--   - ベルが鳴ったペインが裏にあれば通知（ビルドの終わりにベルを鳴らすツールなど）
--   - harbor（セッション保存）の出来事を mosaic のステータスバーに短く出す
local wezterm = require('wezterm')

local M = {}

local THRESHOLD = tonumber(os.getenv('DOTFILES_NOTIFY_SECS') or '') or 15

local function is_focused(window)
   local ok, focused = pcall(function()
      return window:is_focused()
   end)
   return ok and focused
end

function M.setup()
   wezterm.on('user-var-changed', function(window, pane, name, value)
      if name ~= 'DOTFILES_CMD' or not window then
         return
      end
      local ok, info = pcall(wezterm.json_parse, value)
      if not ok or type(info) ~= 'table' then
         return
      end
      local secs = tonumber(info.secs) or 0
      if secs < THRESHOLD then
         return
      end
      local status = tonumber(info.status) or 0
      local title = (status == 0 and '完了' or ('失敗 (' .. status .. ')')) .. string.format(' %ds', secs)
      local cmd = tostring(info.cmd or ''):sub(1, 120)
      if is_focused(window) and pane:pane_id() == window:active_pane():pane_id() then
         wezterm.emit('mosaic-notify', window, pane, title .. ': ' .. cmd, { seconds = 5, accent = status == 0 and 3 or 2 })
      else
         window:toast_notification('WezTerm: ' .. title, cmd, nil, 8000)
      end
   end)

   wezterm.on('bell', function(window, pane)
      if not window or (is_focused(window) and pane:pane_id() == window:active_pane():pane_id()) then
         return
      end
      window:toast_notification('WezTerm', (pane:get_title() or '') .. ' でベル', nil, 5000)
   end)

   local harbor_msgs = {
      ['harbor.session.saved'] = 'セッションを保存',
      ['harbor.session.restored'] = 'セッションを復元',
      ['harbor.session.deleted'] = 'セッションを削除',
   }
   for event, text in pairs(harbor_msgs) do
      wezterm.on(event, function(window, pane, payload)
         local name = type(payload) == 'table' and payload.name or ''
         wezterm.emit('mosaic-notify', window, pane, text .. ': ' .. tostring(name), { seconds = 3 })
      end)
   end
end

return M
