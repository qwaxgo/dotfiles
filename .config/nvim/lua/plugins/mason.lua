-- Mason のレジストリ（LSP・フォーマッタなどの版の一覧）を、公開から 7 日経ったリリースに固定する。
-- タグは pins/releases.json の mason-registry（scripts/cooldown.lua bump releases が書く）。
-- 読めないとき（dotfiles の外にコピーした設定など）は Mason の既定（最新）。
local function pinned_registry()
  local config = vim.uv.fs_realpath(vim.fn.stdpath("config"))
  if not config then
    return nil
  end
  local pins = vim.fs.normalize(config .. "/../../pins/releases.json")
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(pins), "\n"))
  end)
  local tag = ok and type(data) == "table" and vim.tbl_get(data, "tools", "mason-registry", "tag")
  return tag and ("github:mason-org/mason-registry@" .. tag) or nil
end

local registry = pinned_registry()

return {
  {
    "mason-org/mason.nvim",
    opts = registry and { registries = { registry } } or {},
  },
}
