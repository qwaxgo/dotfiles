-- WezTerm とのつなぎ（WezTerm 側: .config/wezterm/glue/nav.lua）。
--
--   - ユーザー変数 IS_NVIM を立てる。WezTerm はこれを見て Ctrl/Alt+h/j/k/l を Neovim に渡す
--     （WSL・SSH の先ではプロセス名が見えないので、これが頼り）
--   - Neovim の端に着いたら、ユーザー変数 DOTFILES_NAV で WezTerm にペインの移動・サイズ変更を頼む
--
-- やり取りは OSC 1337 SetUserVar だけ。WezTerm の外（Windows Terminal・COSMIC Terminal など）では何もしない。
local M = {}

local function in_wezterm()
  return vim.env.TERM_PROGRAM == "WezTerm" or (vim.env.WEZTERM_PANE ~= nil and vim.env.WEZTERM_PANE ~= "")
end

M.enabled = in_wezterm()

local function send(seq)
  -- 0.12 から: 端末（TUI の stdout）に書く。古い版は Neovim 本体の stdout がそのまま端末
  if vim.api.nvim_ui_send then
    pcall(vim.api.nvim_ui_send, seq)
  else
    io.stdout:write(seq)
  end
end

---@param name string
---@param value string
function M.set_user_var(name, value)
  if not M.enabled then
    return
  end
  send(("\027]1337;SetUserVar=%s=%s\007"):format(name, vim.base64.encode(value)))
end

local seq = 0

---WezTerm にペインの操作を頼む（同じ依頼を続けて送っても変化として届くように連番を付ける）
---@param action "move"|"resize"
---@param dir "left"|"down"|"up"|"right"
---@param amount? integer
---@return boolean sent WezTerm の中で送れたか
function M.request(action, dir, amount)
  if not M.enabled then
    return false
  end
  seq = seq + 1
  M.set_user_var("DOTFILES_NAV", vim.json.encode({ action = action, dir = dir, amount = amount or 3, n = seq }))
  return true
end

function M.setup()
  if not M.enabled then
    return
  end
  local group = vim.api.nvim_create_augroup("dotfiles_wezterm", { clear = true })
  vim.api.nvim_create_autocmd({ "VimEnter", "VimResume" }, {
    group = group,
    callback = function()
      M.set_user_var("IS_NVIM", "true")
    end,
  })
  vim.api.nvim_create_autocmd({ "VimLeavePre", "VimSuspend" }, {
    group = group,
    callback = function()
      M.set_user_var("IS_NVIM", "false")
    end,
  })
end

return M
