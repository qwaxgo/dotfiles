-- LazyVim を読み込んだ Neovim で全キーを書き出す（scripts/genkeys.lua gen の入力）:
--   nvim --headless "+luafile scripts/genkeys-dump.lua" <git リポジトリの中の .lua ファイル>
-- 出力: keys/lazyvim.json（起動時のキー・プラグインを読み込んだ後のキー・git のバッファのキー・LSP のキー）
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(debug.getinfo(1, "S").source:sub(2))))
local out = vim.env.DOTFILES_KEYS_OUT or (root .. "/keys/lazyvim.json")

vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
local lazy = require("lazy")
local names = vim.tbl_map(function(p) return p.name end, lazy.plugins())
pcall(lazy.load, { plugins = names })
-- gitsigns がバッファに付くのと、遅れて定義されるキーを待つ
vim.wait(4000, function() return false end)

local seen = {}
local function add(mode, lhs, rhs, desc, source)
  lhs = vim.fn.keytrans(vim.keycode(lhs))
  if lhs:match("^<Plug>") or lhs:match("^<SNR>") then return end
  local key = mode .. " " .. lhs
  if seen[key] then return end
  seen[key] = { mode = mode, lhs = lhs, rhs = rhs, desc = desc, source = source }
end

for _, mode in ipairs({ "n", "x", "i", "t", "o" }) do
  for _, m in ipairs(vim.api.nvim_buf_get_keymap(0, mode)) do
    add(mode, m.lhs, m.rhs, m.desc, "buffer")
  end
  for _, m in ipairs(vim.api.nvim_get_keymap(mode)) do
    add(mode, m.lhs, m.rhs, m.desc, "global")
  end
end

-- LSP のキーはサーバーがつながったときだけ定義されるので、LazyVim の定義から読む
local opts = require("lazy.core.plugin").values(require("lazy.core.config").plugins["nvim-lspconfig"], "opts", false)
for _, k in ipairs(vim.tbl_get(opts, "servers", "*", "keys") or {}) do
  local modes = type(k.mode) == "table" and k.mode or { k.mode or "n" }
  for _, mode in ipairs(modes) do
    add(mode, k[1], type(k[2]) == "string" and k[2] or nil, k.desc, "lsp")
  end
end

local list = vim.tbl_values(seen)
table.sort(list, function(a, b) return (a.mode .. " " .. a.lhs) < (b.mode .. " " .. b.lhs) end)
local lines = {}
for _, e in ipairs(list) do
  lines[#lines + 1] = "  " .. vim.json.encode(e)
end
vim.fn.mkdir(vim.fs.dirname(out), "p")
vim.fn.writefile(vim.split("[\n" .. table.concat(lines, ",\n") .. "\n]", "\n"), out)
io.stdout:write(("%d keys -> %s\n"):format(#list, out))
vim.cmd("qa!")
