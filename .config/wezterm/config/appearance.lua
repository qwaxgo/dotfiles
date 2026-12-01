-- もとは KevinSilvester/wezterm-config の config/appearance.lua（MIT）。dotfiles で変えたところ:
--   - 配色は組み込みの Catppuccin Mocha（starship・LazyVim と同じ）。colors の表を使うと color_scheme より
--     優先されて、lantern（Leader+t）で配色を選んでも変わらなくなるので、color_scheme だけにする
--   - 背景画像は ~/Pictures/wezterm に画像があるときだけ（utils/backdrops.lua）
--   - タブバーとステータスは mosaic（plugins/init.lua）、タブの見た目は events/tab-title.lua
--   - ウィンドウの枠: Windows はタイトルバーをタブバーに統合（スナップ・FancyZones はそのまま効く）、
--     COSMIC はタイル表示なのでリサイズの枠だけ
local gpu_adapters = require('utils.gpu-adapter')
local backdrops = require('utils.backdrops')
local platform = require('utils.platform')

local decorations = 'RESIZE'
if platform.is_win then
   decorations = 'INTEGRATED_BUTTONS|RESIZE'
elseif platform.is_linux and not platform.is_cosmic then
   decorations = 'TITLE|RESIZE'
end

---@type Config
return {
   max_fps = 120,
   front_end = 'WebGpu', ---@type 'WebGpu' | 'OpenGL' | 'Software'
   webgpu_power_preference = 'HighPerformance',
   webgpu_preferred_adapter = gpu_adapters:pick_best(),
   underline_thickness = '1.5pt',

   -- cursor
   animation_fps = 120,
   cursor_blink_ease_in = 'EaseOut',
   cursor_blink_ease_out = 'EaseOut',
   default_cursor_style = 'BlinkingBlock',
   cursor_blink_rate = 650,

   -- color scheme
   color_scheme = 'Catppuccin Mocha',

   -- background（画像が無ければ nil = 配色の背景）
   background = backdrops:initial_options({ no_img = false }),

   -- scrollbar
   enable_scroll_bar = true,

   -- tab bar（見た目は mosaic と events/tab-title.lua）
   enable_tab_bar = true,
   hide_tab_bar_if_only_one_tab = false,
   use_fancy_tab_bar = false,
   tab_max_width = 28,
   show_tab_index_in_tab_bar = false,
   switch_to_last_active_tab_when_closing_tab = true,
   show_new_tab_button_in_tab_bar = true,

   -- command palette
   command_palette_fg_color = '#b4befe',
   command_palette_bg_color = '#11111b',
   command_palette_font_size = 12,
   command_palette_rows = 25,

   -- window
   window_decorations = decorations,
   window_padding = {
      left = 4,
      right = 4,
      top = 6,
      bottom = 4,
   },
   adjust_window_size_when_changing_font_size = false,
   -- 閉じる前に harbor が保存するので確認は出さない（Leader+q。閉じるボタンは autosave が拾う）
   window_close_confirmation = 'NeverPrompt',
   -- どのペインが選ばれているか分かるように、ほかのペインを少し暗く
   inactive_pane_hsb = {
      saturation = 0.85,
      brightness = 0.7,
   },

   visual_bell = {
      fade_in_function = 'EaseIn',
      fade_in_duration_ms = 150,
      fade_out_function = 'EaseOut',
      fade_out_duration_ms = 250,
      target = 'CursorColor',
   },
}
