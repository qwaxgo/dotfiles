-- lazy.nvim を入れて LazyVim を読み込む（LazyVim starter をもとに、版の固定を足した）
--
-- 版の固定（サプライチェーン対策。公開から 7 日経ったものだけ使う）:
--   - プラグインの版は lazy-lock.json（リポジトリに入れる）。更新は scripts/cooldown.lua bump lazy が
--     7 日前の commit に書き換え、`nvim --headless "+Lazy! restore" +qa` で反映（update スクリプトが両方やる）
--   - :Lazy update / :Lazy sync は最新を取ってくるので使わない（自動の確認 checker も切ってある）
--   - lazy.nvim 自体も lazy-lock.json の commit で入れる
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

---lazy-lock.json に書いてある lazy.nvim の commit（無ければ nil）
local function locked_lazy_commit()
  local lock = vim.fn.stdpath("config") .. "/lazy-lock.json"
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(lock), "\n"))
  end)
  return ok and type(data) == "table" and data["lazy.nvim"] and data["lazy.nvim"].commit or nil
end

if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  local commit = vim.v.shell_error == 0 and locked_lazy_commit()
  if commit then
    out = vim.fn.system({ "git", "-C", lazypath, "checkout", "--quiet", commit })
  end
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- まっさらな PC でも版の固定を守る: lazy.nvim は足りないプラグインを何回かに分けて入れ（1 回目は LazyVim 本体など）、
-- 1 回ごとに lazy-lock.json を「その時点で入っているもの」だけで書き直すので、2 回目以降の版の指定が消えて
-- 最新が入ってしまう。起動時に読んだロックを覚えておき、消えた分はそちらを使う
do
  local ok, original = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath("config") .. "/lazy-lock.json"), "\n"))
  end)
  if ok and type(original) == "table" then
    local Lock = require("lazy.manage.lock")
    local get = Lock.get
    Lock.get = function(plugin)
      return get(plugin) or original[plugin.name]
    end
  end
end

-- Nerd Font が無い PC（目印は ~/.config/dotfiles/no-nerd-font。lua/plugins/no-nerd-font.lua）では lazy.nvim の画面も文字で
vim.g.dotfiles_no_nerd_font = (vim.uv or vim.loop).fs_stat(vim.fn.expand("~/.config/dotfiles/no-nerd-font")) ~= nil

require("lazy").setup({
  spec = {
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    { import = "plugins" },
  },
  defaults = { lazy = false, version = false },
  install = { colorscheme = { "catppuccin", "tokyonight", "habamax" } },
  ui = vim.g.dotfiles_no_nerd_font and {
    icons = {
      cmd = "cmd:", config = "cfg:", event = "ev:", favorite = "*", ft = "ft:", init = "init:", import = "imp:",
      keys = "keys:", lazy = "zz ", loaded = "*", not_loaded = "o", plugin = "plug:", runtime = "rt:",
      require = "req:", source = "src:", start = "start:", task = "+", list = { "*", "->", "+", "-" },
    },
  } or nil,
  -- 新しい版の確認はしない（上の「版の固定」）
  checker = { enabled = false },
  -- luarocks が要るプラグインは使っていない（:checkhealth の警告を出さない）
  rocks = { enabled = false },
  -- 設定ファイルの変更は知らせない（git pull でまとめて変わるため）
  change_detection = { notify = false },
  performance = {
    rtp = {
      disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" },
    },
  },
})
