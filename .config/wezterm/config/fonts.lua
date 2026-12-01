-- もとは KevinSilvester/wezterm-config の config/fonts.lua（MIT）。dotfiles: HackGen Console NF
-- （日本語が全角幅にそろう等幅 + Nerd Fonts。Windows Terminal・Fedora の端末と同じ）。
-- lantern（Leader+f）で一時的に変えられ、選んだものは次から既定になる（lantern の保存先）。
local wezterm = require('wezterm')
local platform = require('utils.platform')

local font_size = platform.is_mac and 13 or 11

---@type Config
return {
   font = wezterm.font_with_fallback({
      { family = 'HackGen Console NF' },
      -- HackGen が無い PC（入れる前）でも文字化けしないように
      { family = 'Symbols Nerd Font Mono' },
      'Noto Sans Mono CJK JP',
   }),
   font_size = font_size,
   -- 合字は使わない（HackGen は合字なし。=> などがそのまま見える）
   harfbuzz_features = { 'calt=0', 'clig=0', 'liga=0' },
   freetype_load_target = 'Normal', ---@type 'Normal'|'Light'|'Mono'|'HorizontalLcd'
   freetype_render_target = 'Normal', ---@type 'Normal'|'Light'|'Mono'|'HorizontalLcd'
   -- IME（Google 日本語入力 / fcitx5）の変換中の文字を WezTerm の中に出す
   use_ime = true,
}
