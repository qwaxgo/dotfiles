-- 自宅 / 職場の許可（~/.config/dotfiles/profile.json）。無いとき・自宅は何でも使える
local M = {}

function M.has(name)
  -- WSL では Linux 側に profile.json が無いことがあるので、setup が目印（no-<名前>）も置く
  if vim.uv.fs_stat(vim.fn.expand("~/.config/dotfiles/no-" .. name)) then return false end
  local ok, p = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(vim.fn.expand("~/.config/dotfiles/profile.json")), "\n"))
  end)
  if not ok or type(p) ~= "table" or p.profile ~= "work" then return true end
  return vim.tbl_contains(p.allow or {}, name)
end

-- LazyVim を使わない: VS Code の中、または setup が目印を置いた（職場で lazyvim の許可が無い）
function M.vanilla()
  return vim.g.vscode ~= nil or vim.uv.fs_stat(vim.fn.expand("~/.config/dotfiles/vanilla-nvim")) ~= nil
    or not M.has("lazyvim")
end

return M
