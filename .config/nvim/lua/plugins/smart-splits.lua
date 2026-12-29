-- ウィンドウの移動とサイズ変更を WezTerm のペインとつなぐ（キーは WezTerm と同じ）:
--   Ctrl+h/j/k/l    移動（端に着いたら WezTerm の隣のペインへ）
--   Alt+h/j/k/l     サイズ（ウィンドウが 1 つなら WezTerm のペインのサイズ）
--   ウィンドウの入れ替えは Vim の <C-w>H/J/K/L（<leader><leader> は LazyVim のファイル検索なので使わない）
--
-- v2 の最終版に固定している（scripts/cooldown.lua の LAZY_FIXED）。v3 は WezTerm との連携が別リポジトリ
-- （backend-wezterm、リリース無し）に分かれたため。v2 の WezTerm 連携（wezterm cli）も WSL の中からは
-- 動かないので使わず、端に着いたときは config/wezterm.lua（ユーザー変数）で WezTerm に頼む。
-- WezTerm の外（Windows Terminal など）では、端で止まるだけ。
-- 職場では LazyVim に無い外部のプラグインは 1 つずつ許可が要る
if not require("config.allow").has("smart-splits") then return {} end

local wez = require("config.wezterm")

local function windows_in_tab()
  local n = 0
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(win).relative == "" then
      n = n + 1
    end
  end
  return n
end

local function resize(dir)
  return function()
    if windows_in_tab() == 1 then
      wez.request("resize", dir, 3)
    else
      require("smart-splits")["resize_" .. dir]()
    end
  end
end

local function move(dir)
  return function()
    require("smart-splits")["move_cursor_" .. dir]()
  end
end

return {
  {
    "mrjones2014/smart-splits.nvim",
    commit = "ac11b8ed1efe7cca7bb3eae9c588163c926c6894", -- v2.1.1-final
    lazy = false, -- IS_NVIM を早く立てるため（軽い）
    opts = {
      multiplexer_integration = false,
      default_amount = 3,
      -- 端に着いたら WezTerm に頼む（WezTerm の外では何もしない＝止まる）
      at_edge = function(ctx)
        wez.request("move", ctx.direction)
      end,
      ignored_buftypes = { "nofile", "quickfix", "prompt" },
      ignored_filetypes = { "NvimTree", "neo-tree" },
    },
    config = function(_, opts)
      require("smart-splits").setup(opts)
      wez.setup()
      -- lazy = false でも VimEnter より後に読まれることがあるので、ここでも立てる
      if vim.v.vim_did_enter == 1 then
        wez.set_user_var("IS_NVIM", "true")
      end
    end,
    keys = {
      { "<C-h>", move("left"), desc = "Window/pane left" },
      { "<C-j>", move("down"), desc = "Window/pane down" },
      { "<C-k>", move("up"), desc = "Window/pane up" },
      { "<C-l>", move("right"), desc = "Window/pane right" },
      { "<A-h>", resize("left"), desc = "Resize left" },
      { "<A-j>", resize("down"), desc = "Resize down" },
      { "<A-k>", resize("up"), desc = "Resize up" },
      { "<A-l>", resize("right"), desc = "Resize right" },
    },
  },
}
