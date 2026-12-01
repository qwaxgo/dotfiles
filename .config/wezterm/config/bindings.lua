-- もとは KevinSilvester/wezterm-config の config/bindings.lua（MIT）。dotfiles で組み直した。
-- キーの方針（docs/keybindings.md にまとめ）:
--   - Win / Super キーは使わない（Windows・PowerToys・COSMIC が使う）
--   - Leader は Ctrl+Space（押して離してから 1 秒以内に次のキー）。Leader の表は plugins/init.lua（chord）
--   - Ctrl+h/j/k/l でペイン移動、Alt+h/j/k/l でサイズ。Neovim の中でも同じキー（glue/nav.lua）
--   - Windows Terminal と同じキー（Ctrl+Shift+C/V/T/W/P/F、Alt+Shift+-/=、Alt+矢印）も効くようにして、
--     職場の Windows Terminal と指の動きをそろえる
--   - Alt+`（日本語入力の切り替え）は使わない
local wezterm = require('wezterm')
local nav = require('glue.nav')
local act = wezterm.action

local keys = {
   -- コピー・貼り付け（Windows Terminal と同じ）
   { key = 'c', mods = 'CTRL|SHIFT', action = act.CopyTo('Clipboard') },
   { key = 'v', mods = 'CTRL|SHIFT', action = act.PasteFrom('Clipboard') },
   { key = 'Insert', mods = 'SHIFT', action = act.PasteFrom('PrimarySelection') },

   -- タブ・ウィンドウ（Windows Terminal と同じ）
   { key = 't', mods = 'CTRL|SHIFT', action = act.SpawnTab('CurrentPaneDomain') },
   { key = 'w', mods = 'CTRL|SHIFT', action = act.CloseCurrentPane({ confirm = true }) },
   { key = 'n', mods = 'CTRL|SHIFT', action = act.SpawnWindow },
   { key = 'Tab', mods = 'CTRL', action = act.ActivateTabRelative(1) },
   { key = 'Tab', mods = 'CTRL|SHIFT', action = act.ActivateTabRelative(-1) },
   { key = 'p', mods = 'CTRL|SHIFT', action = act.ActivateCommandPalette },
   { key = 'f', mods = 'CTRL|SHIFT', action = act.Search({ CaseInSensitiveString = '' }) },
   { key = 'Enter', mods = 'ALT', action = act.ToggleFullScreen },
   { key = 'F11', mods = 'NONE', action = act.ToggleFullScreen },

   -- ペインの分割（Windows Terminal の既定と同じ。Leader+- / Leader+\ でも）
   { key = '_', mods = 'ALT|SHIFT', action = act.SplitVertical({ domain = 'CurrentPaneDomain' }) },
   { key = '-', mods = 'ALT|SHIFT', action = act.SplitVertical({ domain = 'CurrentPaneDomain' }) },
   { key = '+', mods = 'ALT|SHIFT', action = act.SplitHorizontal({ domain = 'CurrentPaneDomain' }) },
   { key = '=', mods = 'ALT|SHIFT', action = act.SplitHorizontal({ domain = 'CurrentPaneDomain' }) },
   { key = 'z', mods = 'ALT|SHIFT', action = act.TogglePaneZoomState },

   -- Leader の代わりの 1 回で押すキー（Windows Terminal には Leader が無いので、windows/terminal/dotfiles.json と同じ
   -- Alt+Shift+＜Leader の後のキー＞。職場で Windows Terminal を使っても指の動きが同じ）
   { key = 'x', mods = 'ALT|SHIFT', action = act.CloseCurrentPane({ confirm = true }) },
   { key = 'c', mods = 'ALT|SHIFT', action = act.SpawnTab('CurrentPaneDomain') },
   { key = 'n', mods = 'ALT|SHIFT', action = act.ActivateTabRelative(1) },
   { key = 'b', mods = 'ALT|SHIFT', action = act.ActivateTabRelative(-1) },
   { key = 'r', mods = 'ALT|SHIFT', action = act.EmitEvent('tabs.manual-update-tab-title') },
   { key = ',', mods = 'ALT|SHIFT', action = act.MoveTabRelative(-1) },
   { key = '<', mods = 'ALT|SHIFT', action = act.MoveTabRelative(-1) },
   { key = '.', mods = 'ALT|SHIFT', action = act.MoveTabRelative(1) },
   { key = '>', mods = 'ALT|SHIFT', action = act.MoveTabRelative(1) },
   { key = 'l', mods = 'ALT|SHIFT', action = act.ShowLauncherArgs({ flags = 'FUZZY|LAUNCH_MENU_ITEMS|DOMAINS' }) },
   { key = '[', mods = 'ALT|SHIFT', action = act.ActivateCopyMode },
   { key = '{', mods = 'ALT|SHIFT', action = act.ActivateCopyMode },
   { key = '/', mods = 'ALT|SHIFT', action = act.Search({ CaseInSensitiveString = '' }) },
   { key = '?', mods = 'ALT|SHIFT', action = act.Search({ CaseInSensitiveString = '' }) },

   -- フォントの大きさ
   { key = '=', mods = 'CTRL', action = act.IncreaseFontSize },
   { key = '-', mods = 'CTRL', action = act.DecreaseFontSize },
   { key = '0', mods = 'CTRL', action = act.ResetFontSize },

   -- スクロール
   { key = 'PageUp', mods = 'SHIFT', action = act.ScrollByPage(-0.75) },
   { key = 'PageDown', mods = 'SHIFT', action = act.ScrollByPage(0.75) },
   { key = 'UpArrow', mods = 'CTRL|SHIFT', action = act.ScrollToPrompt(-1) },
   { key = 'DownArrow', mods = 'CTRL|SHIFT', action = act.ScrollToPrompt(1) },

   -- Leader で覆ったキーを、そのままプログラムに送る:
   --   Leader → Ctrl+Space: Ctrl+Space（LazyVim の補完・選択の拡大）
   --   Leader → Ctrl+h/j/k/l: シェルの Ctrl+k（行末まで消す）などを、隣にペインがあっても
   { key = 'Space', mods = 'LEADER|CTRL', action = act.SendKey({ key = 'Space', mods = 'CTRL' }) },
}
for _, k in ipairs({ 'h', 'j', 'k', 'l' }) do
   table.insert(keys, { key = k, mods = 'LEADER|CTRL', action = act.SendKey({ key = k, mods = 'CTRL' }) })
end
-- ペインの移動とサイズ（Neovim とつながる）
for _, k in ipairs(nav.keys({ move_mods = 'CTRL', resize_mods = 'ALT', amount = 3 })) do
   table.insert(keys, k)
end
-- タブを番号で（Alt+1..9。Windows Terminal は Ctrl+Alt+数字 なのでそれも）
for i = 1, 9 do
   table.insert(keys, { key = tostring(i), mods = 'ALT', action = act.ActivateTab(i - 1) })
   table.insert(keys, { key = tostring(i), mods = 'CTRL|ALT', action = act.ActivateTab(i - 1) })
end

local mouse_bindings = {
   -- Ctrl+クリックでリンクを開く
   {
      event = { Up = { streak = 1, button = 'Left' } },
      mods = 'CTRL',
      action = act.OpenLinkAtMouseCursor,
   },
}

---@type Config
return {
   disable_default_key_bindings = true,
   leader = { key = 'Space', mods = 'CTRL', timeout_milliseconds = 1000 },
   keys = keys,
   key_tables = {
      -- コピーモードと検索は WezTerm の既定（vi 風）を使う
      copy_mode = wezterm.gui and wezterm.gui.default_key_tables().copy_mode or nil,
      search_mode = wezterm.gui and wezterm.gui.default_key_tables().search_mode or nil,
   },
   mouse_bindings = mouse_bindings,
}
