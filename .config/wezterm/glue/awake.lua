-- スリープさせない（長いビルドやダウンロードの間）を WezTerm から切り替える。
--   Windows + PowerToys: PowerToys Awake の設定（モード）を書き換える。トレイの Awake の表示も変わり、
--                        PowerToys 側で切っても WezTerm の表示に反映される
--   Windows（PowerToys なし）: glue/awake.ps1（SetThreadExecutionState）を WezTerm が終わるまで
--   Linux: systemd-inhibit（COSMIC など、logind に従うデスクトップならどれでも）
local wezterm = require('wezterm')
local platform = require('utils.platform')

local M = {}

local sep = platform.is_win and '\\' or '/'
local TMP = os.getenv('TEMP') or os.getenv('XDG_RUNTIME_DIR') or '/tmp'
local PIDFILE = TMP .. sep .. 'wezterm-awake-' .. (os.getenv('USERNAME') or os.getenv('USER') or 'me') .. '.pid'

local function read(path)
   local f = io.open(path, 'rb')
   if not f then
      return nil
   end
   local s = f:read('*a')
   f:close()
   return s
end

local function write(path, s)
   local f = io.open(path, 'wb')
   if not f then
      return false
   end
   f:write(s)
   f:close()
   return true
end

-- PowerToys Awake の設定ファイル（PowerToys はこのファイルを見張っていて、書き換えるとすぐ反映する）
local PT_AWAKE = (os.getenv('LOCALAPPDATA') or '') .. '\\Microsoft\\PowerToys\\Awake\\settings.json'
local PT_MODE = { passive = 0, indefinite = 1 }

local function pt_settings()
   local s = read(PT_AWAKE)
   if not s then
      return nil
   end
   local ok, data = pcall(wezterm.json_parse, s)
   return ok and type(data) == 'table' and data or nil
end

local function use_powertoys()
   return platform.powertoys ~= nil and pt_settings() ~= nil
end

---いまスリープを止めているか
function M.active()
   if use_powertoys() then
      local s = pt_settings()
      return s and s.properties and s.properties.mode ~= PT_MODE.passive
   end
   local pid = read(PIDFILE)
   return pid ~= nil and pid ~= ''
end

local function pid_of_wezterm()
   local ok, pid = pcall(function()
      return wezterm.procinfo.pid()
   end)
   return ok and pid or nil
end

local function start()
   if use_powertoys() then
      local s = pt_settings()
      s.properties = s.properties or {}
      s.properties.mode = PT_MODE.indefinite
      return write(PT_AWAKE, wezterm.json_encode(s))
   end
   if platform.is_win then
      local pid = pid_of_wezterm()
      if not pid then
         return false
      end
      wezterm.background_child_process({
         'pwsh.exe', '-NoLogo', '-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden',
         '-ExecutionPolicy', 'Bypass', '-File', wezterm.config_dir .. '\\glue\\awake.ps1',
         '-ParentPid', tostring(pid), '-PidFile', PIDFILE,
      })
      return true
   end
   -- Linux: sh が自分の PID を書いてから systemd-inhibit に置き換わる（kill でそのまま止まる）
   wezterm.background_child_process({
      'sh', '-c',
      'echo $$ > "$1"; exec systemd-inhibit --what=idle:sleep --who=WezTerm --why="dotfiles: keep awake" sleep infinity',
      'sh', PIDFILE,
   })
   return true
end

local function stop()
   if use_powertoys() then
      local s = pt_settings()
      s.properties = s.properties or {}
      s.properties.mode = PT_MODE.passive
      return write(PT_AWAKE, wezterm.json_encode(s))
   end
   local pid = (read(PIDFILE) or ''):gsub('%s+', '')
   os.remove(PIDFILE) -- awake.ps1 は PID ファイルが消えたら終わる
   if not platform.is_win and pid ~= '' then
      wezterm.run_child_process({ 'kill', pid })
   end
   return true
end

---キーに割り当てる: 切り替えて、ステータスバーに知らせる
function M.toggle_action()
   return wezterm.action_callback(function(window, pane)
      local now_on = not M.active()
      local ok = now_on and start() or stop()
      local how = use_powertoys() and 'PowerToys Awake' or (platform.is_win and 'Windows API' or 'systemd-inhibit')
      local msg = (ok and (now_on and 'スリープしない' or 'スリープ可') or '切り替えられない') .. '（' .. how .. '）'
      wezterm.emit('mosaic-notify', window, pane, msg, { seconds = 3, icon = wezterm.nerdfonts.md_coffee })
   end)
end

---mosaic のモジュール: スリープを止めている間だけコーヒーのアイコン
function M.module()
   return function()
      if not M.active() then
         return { enabled = false, update = 5 }
      end
      return {
         enabled = true,
         update = 5,
         accent = 4,
         icon = { enabled = true, value = wezterm.nerdfonts.md_coffee },
         text = { enabled = false },
      }
   end
end

return M
