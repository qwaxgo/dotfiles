-- Nerd Font が無い PC（職場で font の許可が無く、端末が Cascadia Mono）では、アイコンを文字に替える。
-- 目印は ~/.config/dotfiles/no-nerd-font（linux/core/install.sh と windows/setup-*.ps1 が、許可に合わせて置く・消す）。
-- 目印が無ければ何もしない（自宅と許可のある職場は LazyVim のまま）
if not vim.g.dotfiles_no_nerd_font then
  return {}
end

local kinds = {}
for _, k in ipairs({
  "Array", "Boolean", "Class", "Codeium", "Color", "Control", "Collapsed", "Constant", "Constructor", "Copilot",
  "Enum", "EnumMember", "Event", "Field", "File", "Folder", "Function", "Interface", "Key", "Keyword", "Method",
  "Module", "Namespace", "Null", "Number", "Object", "Operator", "Package", "Property", "Reference", "Snippet",
  "String", "Struct", "Supermaven", "TabNine", "Text", "TypeParameter", "Unit", "Value", "Variable",
}) do
  kinds[k] = ""
end
local diagnostics = { Error = "E ", Warn = "W ", Hint = "H ", Info = "I " }

return {
  -- ファイルの種類のアイコン（ファイラー・ピッカー・バッファの列・ステータス行）
  { "nvim-mini/mini.icons", opts = { style = "ascii" } },

  -- LazyVim の診断・git・補完の種類のアイコン
  {
    "LazyVim/LazyVim",
    opts = {
      icons = {
        misc = { dots = "..." },
        diagnostics = diagnostics,
        git = { added = "+", modified = "~", removed = "-" },
        kinds = kinds,
      },
    },
  },

  -- ステータス行の区切り（既定は Powerline の三角）
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.section_separators = ""
      opts.options.component_separators = "|"
    end,
  },

  -- バッファの列の閉じる・変更の印
  {
    "akinsho/bufferline.nvim",
    opts = function(_, opts)
      opts.options = opts.options or {}
      opts.options.buffer_close_icon = "x"
      opts.options.close_icon = "x"
      opts.options.modified_icon = "*"
      opts.options.left_trunc_marker = "<"
      opts.options.right_trunc_marker = ">"
    end,
  },

  -- キーの一覧
  {
    "folke/which-key.nvim",
    opts = { icons = { mappings = false, breadcrumb = ">", separator = "->", group = "+", ellipsis = "..." } },
  },

  -- ダッシュボード・ピッカー・通知
  {
    "folke/snacks.nvim",
    opts = function(_, opts)
      local keys = vim.tbl_get(opts, "dashboard", "preset", "keys")
      for _, k in ipairs(keys or {}) do
        k.icon = ""
      end
      opts.picker = vim.tbl_deep_extend("force", opts.picker or {}, {
        icons = {
          files = { enabled = false, dir = "+ ", dir_open = "- ", file = "  " },
          keymaps = { nowait = "! " },
          undo = { saved = "* " },
          ui = { live = "* " },
          git = { enabled = false, commit = "", ignored = "i", unmerged = "U", added = "A", deleted = "D", renamed = "R" },
          diagnostics = diagnostics,
          lsp = { unavailable = "-", enabled = "+ ", disabled = "- ", attached = "* " },
          kinds = kinds,
        },
      })
      opts.notifier = vim.tbl_deep_extend("force", opts.notifier or {}, {
        icons = { error = "E ", warn = "W ", info = "I ", debug = "D ", trace = "T " },
      })
    end,
  },
}
