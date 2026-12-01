-- LazyVim の既定に足すオプション（既定: https://www.lazyvim.org/configuration/general）
-- WSL のクリップボード: Windows 側の win32yank.exe（linux/install-*.sh のステップ windows が入れる）を
-- Neovim が自動で使う。clip.exe は日本語が化けるので使わない。

-- 開発コンテナの中（.local/bin/devc が開く）: win32yank も wl-clipboard も無いので、コピーは OSC 52 で
-- 端末（Windows Terminal など）へ送る。貼り付けは端末の機能（Ctrl+Shift+V）で。OSC 52 の読み出しは
-- 対応しない端末で止まるので、"+ からの貼り付けは無名レジスタを返す
if vim.uv.fs_stat("/.dockerenv") or vim.uv.fs_stat("/run/.containerenv") then
  local osc52 = require("vim.ui.clipboard.osc52")
  local function paste()
    return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
  end
  vim.g.clipboard = {
    name = "OSC 52 (container)",
    copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
  }
end
