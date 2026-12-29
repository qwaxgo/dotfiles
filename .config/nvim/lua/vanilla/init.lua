-- プラグインなしの Neovim（職場で LazyVim の許可が無いとき）と、VS Code の中の vscode-neovim。
-- キーは LazyVim から生成した vanilla/generated.lua。プラグインは smart-splits だけ（あれば使う）
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

local o = vim.opt
o.number, o.relativenumber = true, true
o.ignorecase, o.smartcase = true, true
o.expandtab, o.shiftwidth, o.tabstop, o.shiftround = true, 2, 2, true
o.splitright, o.splitbelow = true, true
o.undofile, o.confirm, o.wrap = true, true, false
o.clipboard = vim.env.SSH_TTY and "" or "unnamedplus"
o.completeopt = "menu,menuone,noselect"
o.path:append("**")
if vim.fn.executable("rg") == 1 then
  o.grepprg = "rg --vimgrep --smart-case"
  o.grepformat = "%f:%l:%c:%m"
end

local H = require("vanilla.helpers")
local vscode = vim.g.vscode and require("vscode") or nil

for _, k in ipairs(require("vanilla.generated")(H)) do
  local mode, lhs = k[1], k[2]
  local rhs
  if vscode and k.vsc then
    rhs = function() vscode.action(k.vsc) end
  elseif k.rhs then
    rhs = k.rhs
  elseif k.run and not vscode then
    rhs = k.run
  elseif k.missing then
    rhs = function() vim.notify("このキーは使えません: " .. k.desc, vim.log.levels.WARN) end
  end
  if rhs then
    vim.keymap.set(mode, lhs, rhs, { desc = k.desc, expr = k.expr or nil, silent = true })
  end
end

if not vscode then
  pcall(vim.cmd.colorscheme, "catppuccin")
  -- smart-splits（LazyVim に無い外部のプラグイン。許可があるときだけ setup が置く）
  if require("config.allow").has("smart-splits") and pcall(require, "smart-splits") then
    local spec = require("plugins.smart-splits")[1]
    spec.config(nil, spec.opts)
    for _, key in ipairs(spec.keys) do
      vim.keymap.set("n", key[1], key[2], { desc = key.desc })
    end
  end
end
