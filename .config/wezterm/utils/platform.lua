-- もとは KevinSilvester/wezterm-config の utils/platform.lua（MIT）。dotfiles で、デスクトップ環境と
-- 連携先（PowerToys・COSMIC）の検出を足した。どれも設定の読み込み時に 1 回だけ調べる。
local wezterm = require('wezterm')

local function is_found(str, pattern)
   return string.find(str, pattern) ~= nil
end

local function file_exists(path)
   local f = io.open(path, 'r')
   if f then
      f:close()
      return true
   end
   return false
end

---@alias PlatformType 'windows' | 'linux' | 'mac'

local is_win = is_found(wezterm.target_triple, 'windows')
local is_linux = is_found(wezterm.target_triple, 'linux')
local is_mac = is_found(wezterm.target_triple, 'apple')

local M = {
   os = is_win and 'windows' or is_linux and 'linux' or is_mac and 'mac' or error('Unknown platform'),
   is_win = is_win,
   is_linux = is_linux,
   is_mac = is_mac,
   home = wezterm.home_dir,
}

-- デスクトップ: COSMIC / GNOME / KDE など（Linux のみ）
local desktop = (os.getenv('XDG_CURRENT_DESKTOP') or ''):lower()
M.desktop = desktop
M.is_cosmic = is_linux and is_found(desktop, 'cosmic')
M.is_wayland = is_linux and os.getenv('WAYLAND_DISPLAY') ~= nil

-- 職場などで dotfiles の機能を絞るときの指定（windows/setup-*.ps1 が書く。無ければ自宅の既定）:
--   ~/.config/dotfiles/profile.json  { "profile": "work", "allow": ["powertoys", "kanata"] }
local function read_profile()
   local path = M.home .. '/.config/dotfiles/profile.json'
   local f = io.open(path, 'r')
   if not f then
      return { profile = 'home', allow = {} }
   end
   local s = f:read('*a')
   f:close()
   local ok, data = pcall(wezterm.json_parse, s)
   if not ok or type(data) ~= 'table' then
      wezterm.log_warn('dotfiles: ' .. path .. ' を読めない')
      return { profile = 'home', allow = {} }
   end
   return data
end
M.profile = read_profile()

---ツールを使ってよいか（自宅は全部、職場は profile.json の allow にあるものだけ）
---@param name string
function M.allowed(name)
   if M.profile.profile ~= 'work' then
      return true
   end
   for _, v in ipairs(M.profile.allow or {}) do
      if v == name then
         return true
      end
   end
   return false
end

-- PowerToys（Windows）: 入っていて、職場では許可されているとき
M.powertoys = nil
if is_win then
   local candidates = {
      (os.getenv('LOCALAPPDATA') or '') .. '\\PowerToys',
      (os.getenv('ProgramFiles') or 'C:\\Program Files') .. '\\PowerToys',
   }
   for _, dir in ipairs(candidates) do
      if file_exists(dir .. '\\PowerToys.exe') then
         M.powertoys = { dir = dir, awake = dir .. '\\PowerToys.Awake.exe' }
         break
      end
   end
   if M.powertoys and not M.allowed('powertoys') then
      M.powertoys = nil
   end
end

return M
