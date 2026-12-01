-- システムの情報をステータスバー（mosaic）に出す。
--   Linux: mosaic の cpu・ram・network・disk（/proc を読む）をそのまま使い、GPU だけ足す（sysfs）
--   Windows: mosaic のものは隠れるので、glue/sysinfo.ps1 を裏で 1 つ動かし、その JSON を読む
-- どちらも描画のたびに重い処理をしない（ファイルを読むだけ、それも mosaic の update で 3 秒に 1 回）。
local wezterm = require('wezterm')
local platform = require('utils.platform')

local nf = wezterm.nerdfonts
local M = {}

local OUT = (os.getenv('TEMP') or os.getenv('TMPDIR') or '/tmp')
   .. (platform.is_win and '\\' or '/')
   .. 'wezterm-sysinfo-'
   .. (os.getenv('USERNAME') or os.getenv('USER') or 'me')
   .. '.json'

local function read(path)
   local f = io.open(path, 'rb')
   if not f then
      return nil
   end
   local s = f:read('*a')
   f:close()
   return s
end

local function find_pwsh()
   local candidates = {
      (os.getenv('ProgramFiles') or 'C:\\Program Files') .. '\\PowerShell\\7\\pwsh.exe',
      (os.getenv('LOCALAPPDATA') or '') .. '\\Microsoft\\WindowsApps\\pwsh.exe',
   }
   for _, p in ipairs(candidates) do
      local f = io.open(p, 'r')
      if f then
         f:close()
         return p
      end
   end
   return 'pwsh.exe'
end

---Windows: 収集スクリプトを（まだなら）起動する。GUI のプロセスごとに 1 回
function M.start_sampler()
   if not platform.is_win or wezterm.GLOBAL.dotfiles_sysinfo_started then
      return
   end
   wezterm.GLOBAL.dotfiles_sysinfo_started = true
   local ok, pid = pcall(function()
      return wezterm.procinfo.pid()
   end)
   if not ok or not pid then
      wezterm.log_warn('dotfiles: wezterm.procinfo.pid() が無い（古い WezTerm）。sysinfo は使わない')
      return
   end
   wezterm.background_child_process({
      find_pwsh(),
      '-NoLogo',
      '-NoProfile',
      '-NonInteractive',
      '-WindowStyle',
      'Hidden',
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      wezterm.config_dir .. '\\glue\\sysinfo.ps1',
      '-ParentPid',
      tostring(pid),
      '-Out',
      OUT,
   })
end

local cache = { at = 0, data = nil }
local function sysinfo()
   local now = os.time()
   if now - cache.at >= 2 then
      cache.at = now
      local s = read(OUT)
      local ok, data = pcall(wezterm.json_parse, s or '')
      cache.data = ok and type(data) == 'table' and data or nil
      -- 古すぎる（収集が止まった）なら出さない
      if cache.data and cache.data.at and now - cache.data.at > 30 then
         cache.data = nil
      end
   end
   return cache.data
end

local function human_rate(bytes)
   bytes = tonumber(bytes) or 0
   if bytes >= 1024 * 1024 then
      return string.format('%.1fM', bytes / 1024 / 1024)
   elseif bytes >= 1024 then
      return string.format('%.0fK', bytes / 1024)
   end
   return string.format('%dB', bytes)
end

local function pct_tint(v, warn_at, crit_at)
   if v >= crit_at then
      return 2 -- red（theme.ansi の番号）
   elseif v >= warn_at then
      return 4 -- yellow
   end
   return nil
end

local function module(fn)
   return function()
      local d = sysinfo()
      if not d then
         return { enabled = false }
      end
      local spec = fn(d)
      if not spec then
         return { enabled = false }
      end
      spec.enabled = true
      spec.can_hide = true
      spec.update = 3
      return spec
   end
end

-- Linux の GPU 使用率: AMD と Intel（新しめのドライバ）は sysfs の gpu_busy_percent にある
local function linux_gpu()
   for i = 0, 3 do
      local v = read('/sys/class/drm/card' .. i .. '/device/gpu_busy_percent')
      if v then
         return tonumber(v)
      end
   end
   return nil
end

---mosaic.setup の modules に足すもの。名前は sys_*（mosaic の組み込みと被らないように）
function M.modules()
   if platform.is_win then
      return {
         sys_cpu = module(function(d)
            return d.cpu and {
               tint = pct_tint(d.cpu, 70, 90),
               icon = { enabled = true, value = nf.oct_cpu, padding = { right = 1 } },
               text = { enabled = true, value = d.cpu .. '%' },
            }
         end),
         sys_ram = module(function(d)
            return d.ram and {
               tint = pct_tint(d.ram, 80, 92),
               icon = { enabled = true, value = nf.fa_memory, padding = { right = 1 } },
               text = {
                  enabled = true,
                  value = string.format('%s/%sG', d.ram_used_gb, d.ram_total_gb),
                  variants = { d.ram .. '%' },
               },
            }
         end),
         sys_gpu = module(function(d)
            return d.gpu and {
               tint = pct_tint(d.gpu, 70, 95),
               icon = { enabled = true, value = nf.md_expansion_card, padding = { right = 1 } },
               text = {
                  enabled = true,
                  value = string.format('%d%% %sG %d°C', d.gpu, d.vram_used_gb, d.gpu_temp or 0),
                  variants = { d.gpu .. '%' },
               },
            }
         end),
         sys_net = module(function(d)
            return d.net_rx and {
               icon = { enabled = true, value = nf.md_swap_vertical, padding = { right = 1 } },
               text = {
                  enabled = true,
                  value = string.format('↓%s ↑%s', human_rate(d.net_rx), human_rate(d.net_tx)),
                  variants = { '↓' .. human_rate(d.net_rx) },
               },
            }
         end),
         sys_disk = module(function(d)
            return d.disk and {
               tint = pct_tint(d.disk, 85, 95),
               icon = { enabled = true, value = nf.md_harddisk, padding = { right = 1 } },
               text = { enabled = true, value = d.disk .. '%' },
            }
         end),
         sys_battery = module(function(d)
            return d.battery and {
               tint = (not d.charging) and pct_tint(100 - d.battery, 80, 90) or nil,
               icon = {
                  enabled = true,
                  value = d.charging and nf.md_battery_charging or nf.md_battery,
                  padding = { right = 1 },
               },
               text = { enabled = true, value = d.battery .. '%' },
            }
         end),
      }
   end
   -- Linux: CPU などは mosaic の組み込み（cpu・ram・network・disk・battery）を別名で
   return {
      sys_cpu = 'cpu',
      sys_ram = 'ram',
      sys_net = 'network',
      sys_disk = 'disk',
      sys_battery = 'battery',
      sys_gpu = function()
         local v = linux_gpu()
         if not v then
            return { enabled = false }
         end
         return {
            enabled = true,
            can_hide = true,
            update = 3,
            tint = pct_tint(v, 70, 95),
            icon = { enabled = true, value = nf.md_expansion_card, padding = { right = 1 } },
            text = { enabled = true, value = v .. '%' },
         }
      end,
   }
end

return M
