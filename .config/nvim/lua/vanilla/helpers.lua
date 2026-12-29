-- プラグインなしの Neovim で、LazyVim の画面の代わりをする小さな関数
local H = {}

function H.feed(keys)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "n", false)
end

local function pick(items, prompt, open)
  vim.ui.select(items, { prompt = prompt }, function(choice)
    if choice then open(choice) end
  end)
end

local function edit(path) vim.cmd.edit(vim.fn.fnameescape(path)) end

function H.files(dir)
  if vim.fn.executable("rg") == 0 then return H.feed(":find ") end
  vim.ui.input({ prompt = "ファイル名の一部: " }, function(word)
    if word == nil then return end
    local found = vim.fn.systemlist({ "rg", "--files", "--hidden", "-g", "!.git", "--iglob", "*" .. word .. "*", dir or "." })
    pick(vim.list_slice(found, 1, 40), "ファイル", edit)
  end)
end

function H.grep(word)
  local function go(w)
    if not w or w == "" then return end
    vim.cmd("silent grep! " .. vim.fn.shellescape(w, true))
    vim.cmd("copen")
  end
  if word then go(word) else vim.ui.input({ prompt = "検索: " }, go) end
end

function H.replace() H.feed(":%s///gc<Left><Left><Left><Left>") end
function H.recent()
  local files = vim.tbl_filter(function(f) return vim.fn.filereadable(f) == 1 end, vim.v.oldfiles)
  pick(vim.list_slice(files, 1, 40), "最近のファイル", edit)
end

function H.buffers()
  local bufs = vim.tbl_filter(function(b) return vim.bo[b].buflisted end, vim.api.nvim_list_bufs())
  vim.ui.select(bufs, {
    prompt = "バッファ",
    format_item = function(b) return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(b), ":~:.") end,
  }, function(b) if b then vim.api.nvim_set_current_buf(b) end end)
end

function H.bufdelete()
  local cur = vim.api.nvim_get_current_buf()
  vim.cmd("bprevious")
  if vim.api.nvim_get_current_buf() == cur then vim.cmd("enew") end
  vim.cmd("confirm bdelete " .. cur)
end

function H.bufonly()
  local cur = vim.api.nvim_get_current_buf()
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if b ~= cur and vim.bo[b].buflisted and not vim.bo[b].modified then vim.api.nvim_buf_delete(b, {}) end
  end
end

function H.diagnostics(buf)
  if buf then vim.diagnostic.setloclist() else vim.diagnostic.setqflist() end
end

function H.terminal()
  if vim.bo.buftype == "terminal" then return vim.cmd("close") end
  vim.cmd("botright 15split | terminal")
  vim.cmd("startinsert")
end

function H.lazygit()
  if vim.fn.executable("lazygit") == 0 then return H.git("status") end
  vim.cmd("tabnew | terminal lazygit")
  vim.cmd("startinsert")
end

function H.git(args) vim.cmd("botright 15split | terminal git " .. args) end

return H
