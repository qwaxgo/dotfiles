-- プラグインを plugins-lock.json の commit に固定して読み込む。
--
-- wezterm.plugin.require(url) は、初めての URL なら最新を clone してすぐ実行し、update_all で最新に
-- する。7 日待つ方針（scripts/cooldown.lua）と合わないので、require の前に、WezTerm と同じフォルダ・
-- 同じ名前で、ロックの commit を置いておく。フォルダがあれば require は clone も更新もしない。
-- プラグイン同士の依存（harbor が warp.wz を require する、など）も同じ URL なので固定が効く。
--
-- ふだんは setup / update スクリプトが `nvim -l scripts/cooldown.lua apply-wezterm` で済ませているので、
-- ここは .git/HEAD を読んで合っているか確かめるだけ（数ミリ秒）。ずれていれば git で直す。
local wezterm = require('wezterm')
local platform = require('utils.platform')

local M = {}

local sep = platform.is_win and '\\' or '/'

local function plugins_dir()
   if platform.is_win then
      return (os.getenv('APPDATA') or (wezterm.home_dir .. '\\AppData\\Roaming')) .. '\\wezterm\\plugins'
   end
   local data = os.getenv('XDG_DATA_HOME')
   if not data or data == '' then
      data = wezterm.home_dir .. '/.local/share'
   end
   return data .. '/wezterm/plugins'
end

-- WezTerm の compute_repo_dir と同じ（/ → sZs、: → sCs、. → sDs）
local function encode(url)
   return (url:gsub('[^%w%-_]', function(c)
      if c == '/' or c == '\\' then
         return 'sZs'
      elseif c == ':' then
         return 'sCs'
      elseif c == '.' then
         return 'sDs'
      end
      return 'u' .. string.byte(c)
   end))
end

local function read(path)
   local f = io.open(path, 'rb')
   if not f then
      return nil
   end
   local s = f:read('*a')
   f:close()
   return s
end

local function git(args)
   local cmd = { 'git' }
   for _, a in ipairs(args) do
      cmd[#cmd + 1] = a
   end
   local ok, stdout, stderr = wezterm.run_child_process(cmd)
   return ok, (stdout or '') .. (stderr or '')
end

---@return table<string, {url: string, commit: string, ref: string}>
local function load_lock()
   local s = read(wezterm.config_dir .. '/plugins-lock.json')
   if not s then
      wezterm.log_error('dotfiles: plugins-lock.json が無い')
      return {}
   end
   local lock = wezterm.json_parse(s)
   local by_url = {}
   for _, p in ipairs(lock.plugins or {}) do
      by_url[p.url] = p
   end
   return by_url
end

local LOCK = load_lock()
local ROOT = plugins_dir()

---ロックの commit になっているか確かめ、違えば clone / checkout する。成功すれば true
---@param p {url: string, commit: string}
local function ensure(p)
   local dir = ROOT .. sep .. encode(p.url)
   local head = read(dir .. sep .. '.git' .. sep .. 'HEAD')
   if head and head:gsub('%s+$', '') == p.commit then
      return true
   end
   wezterm.log_info('dotfiles: ' .. p.url .. ' を ' .. p.commit:sub(1, 9) .. ' に')
   if not head then
      local ok, out = git({ 'clone', '--quiet', '--filter=blob:none', '--no-checkout', p.url, dir })
      if not ok then
         wezterm.log_error('dotfiles: clone できない ' .. p.url .. ': ' .. out)
         return false
      end
   else
      git({ '-C', dir, 'fetch', '--quiet', 'origin' })
   end
   local ok, out = git({ '-C', dir, '-c', 'advice.detachedHead=false', 'checkout', '--quiet', '--detach', p.commit })
   if not ok then
      git({ '-C', dir, 'fetch', '--quiet', 'origin', p.commit })
      ok, out = git({ '-C', dir, '-c', 'advice.detachedHead=false', 'checkout', '--quiet', '--detach', p.commit })
   end
   if not ok then
      wezterm.log_error('dotfiles: ' .. p.url .. ' を固定できない: ' .. out)
   end
   return ok
end

---全部を確かめる（依存だけのもの、warp.wz なども先に置く）。git を起動するので wezterm.lua の
---いちばん外側から呼ぶ（require の中で子プロセスを起動すると、読み込み中は coroutine のエラーになる）
function M.ensure_all()
   local ok_all = true
   for _, p in pairs(LOCK) do
      ok_all = ensure(p) and ok_all
   end
   return ok_all
end

---ロックにある URL のプラグインを読み込む。ロックに無い URL は読み込まない（固定できないので）
---@param url string
---@return table|nil
function M.require(url)
   if not LOCK[url] then
      wezterm.log_error('dotfiles: ' .. url .. ' は plugins-lock.json に無いので読み込まない')
      return nil
   end
   local ok, plugin = pcall(wezterm.plugin.require, url)
   if not ok then
      wezterm.log_error('dotfiles: ' .. url .. ' を読み込めない: ' .. tostring(plugin))
      return nil
   end
   return plugin
end

return M
