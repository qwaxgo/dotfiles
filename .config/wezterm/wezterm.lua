-- WezTerm（Windows と Fedora の両方。~/.config/wezterm にリンクされる）
--
-- 土台: KevinSilvester/wezterm-config（MIT、LICENSE.KevinSilvester）。手を入れたファイルは先頭に書いてある。
-- プラグイン: sravioli の harbor・chord・mosaic・lantern（と依存の warp・memo・warden・log・ribbon・sigil）。
--   版は plugins-lock.json に固定（公開から 7 日経ったもの。scripts/cooldown.lua bump wezterm で更新）。
-- つなぎ（glue/）: Neovim とのペイン移動、Windows のシステム情報、スリープ防止、ファイルマネージャ、通知。
-- キーの一覧: docs/keybindings.md（Leader → ? でも出る）
local wezterm = require('wezterm')
local Config = require('config')
local pins = require('plugins.pins')

-- プラグインをロックの版に（git を起動するので、require の中ではなくここで）
pins.ensure_all()

require('utils.backdrops'):scan_images_dir():random()

require('events.tab-title').setup({
   hide_active_tab_unseen = true,
   unseen_icon = 'numbered_box',
   show_progress = true,
})
require('events.new-tab-button').setup()
require('glue.nav').setup()
require('glue.notify').setup()

local config = Config:init()
   :append(require('config.appearance'))
   :append(require('config.bindings'))
   :append(require('config.domains'))
   :append(require('config.fonts'))
   :append(require('config.general'))
   :append(require('config.launch')).options

require('plugins').apply(config)

-- harbor の gui-startup の後に（前回のワークスペースを戻したら窓を増やさない）
require('events.gui-startup').setup()

return config
