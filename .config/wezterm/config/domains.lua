-- もとは KevinSilvester/wezterm-config の config/domains.lua（MIT）。dotfiles で書き換え:
-- WSL のディストロは決め打ちせず、入っているものから作る（自宅は FedoraLinux-*、職場は Ubuntu-*）。
-- Rancher Desktop・Docker Desktop が作る内部用のディストロは出さない。
local wezterm = require('wezterm')
local platform = require('utils.platform')

local HIDDEN = { '^rancher%-desktop', '^docker%-desktop' }

local function hidden(name)
   for _, pat in ipairs(HIDDEN) do
      if name:match(pat) then
         return true
      end
   end
   return false
end

---@type Config
local options = {
   ssh_domains = {},
   unix_domains = {},
   wsl_domains = {},
}

if platform.is_win then
   local ok, defaults = pcall(wezterm.default_wsl_domains)
   for _, d in ipairs(ok and defaults or {}) do
      if not hidden(d.distribution or '') then
         -- ログインシェル（install.sh が zsh にする）をホームで開く
         d.default_cwd = '~'
         table.insert(options.wsl_domains, d)
      end
   end
end

-- ~/.ssh/config の Host から SSH ドメインを作る（ラズパイなど。WezTerm の多重化は使わない）
local ok_ssh, ssh = pcall(wezterm.enumerate_ssh_hosts)
if ok_ssh then
   for host, _ in pairs(ssh or {}) do
      if not host:find('[%*%?]') then
         table.insert(options.ssh_domains, {
            name = 'SSH:' .. host,
            remote_address = host,
            multiplexing = 'None',
            assume_shell = 'Posix',
         })
      end
   end
end

return options
