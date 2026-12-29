-- LazyVim (https://www.lazyvim.org). Linked to ~/.config/nvim by linux/install-*.sh (step "link").
-- 職場で lazyvim の許可が無いときと VS Code の中では、プラグインなしの設定（lua/vanilla）
if require("config.allow").vanilla() then
  require("vanilla")
else
  require("config.lazy")
end
