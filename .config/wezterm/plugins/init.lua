-- プラグインの読み込みと設定、プラグイン同士・ベースの設定とのつなぎ。
--
--   harbor  ワークスペースの選択、セッションの保存と復元（resurrect.wezterm 相当。スクロールバックも）
--   chord   Leader キーの対応表・モード（サイズ変更など）・コマンドの検索・キーのヒント
--   mosaic  ステータスバー（ヒント・セッションの印・システムの情報・通知）
--   lantern 配色・フォント・不透明度などをその場で選ぶ（選んだものは次からの既定になる）
--
-- つなぎ:
--   - harbor の選択画面のキーのヒントを chord 経由で mosaic のバーに出す（harbor.set_picker_adapter）
--   - harbor の保存・復元を mosaic の通知に（glue/notify.lua）
--   - Windows の CPU などは mosaic に無いので glue/system.lua、スリープ防止は glue/awake.lua
-- どれかのプラグインが読めなくても、WezTerm 自体は素の設定で起動する（各所で nil を確かめる）。
local wezterm = require('wezterm')
local pins = require('plugins.pins')
local platform = require('utils.platform')
local system = require('glue.system')
local awake = require('glue.awake')

local act = wezterm.action
local nf = wezterm.nerdfonts

local M = {}

local function vim_list_extend(dst, src)
   for _, v in ipairs(src) do
      dst[#dst + 1] = v
   end
   return dst
end

local function exists(path)
   local ok, entries = pcall(wezterm.read_dir, path)
   return ok and entries ~= nil
end

---@param config table 組み立て中の設定（keys・key_tables・leader が入っている）
---@return table plugins 読み込めたプラグイン（無いものは nil）
function M.apply(config)
   local p = {
      harbor = pins.require('https://github.com/sravioli/harbor.wz'),
      chord = pins.require('https://github.com/sravioli/chord.wz'),
      mosaic = pins.require('https://github.com/sravioli/mosaic.wz'),
      lantern = pins.require('https://github.com/sravioli/lantern.wz'),
   }
   local home = wezterm.home_dir

   -- ------------------------------------------------------------------ harbor
   if p.harbor then
      local roots = {}
      for _, dir in ipairs({ home .. '/src', home .. '/source/repos', home .. '/.dotfiles' }) do
         if exists(dir) then
            roots[#roots + 1] = { path = dir, max_depth = 3 }
         end
      end
      p.harbor.setup({
         sources = {
            projects = { roots = roots, include_roots = false },
            dirs = { paths = { home } },
            domains = { ignore_patterns = { 'rancher%-desktop', 'docker%-desktop' } },
         },
         picker = {
            -- キーのヒントは mosaic のバー（chord 経由）に出す
            hint_position = p.chord and 'status' or 'top',
         },
         sessions = {
            -- 閉じるボタンや最後のペインを閉じたときは harbor.action.quit を通らないので、定期的に保存
            autosave = { enabled = true, interval = 180, on_focus_lost = true },
            -- 起動したら前回のワークスペースを戻す（events/gui-startup.lua は窓が無いときだけ開く）
            restore_on_startup = os.getenv('DOTFILES_WEZTERM_NO_RESTORE') == nil,
            processes = { allow = { 'nvim', 'lazygit', 'btop', 'htop', 'yazi' } },
         },
      })
      if p.chord then
         p.harbor.set_picker_adapter({
            keys = {},
            open = function(window, pane, session)
               return p.chord.temporary.begin(window, pane, {
                  name = session.key_table,
                  keys = session.bindings,
                  meta = { i = nf.md_anchor, txt = 'HARBOR', bg = '#89b4fa' },
               })
            end,
         })
      end
      p.harbor.apply_to_config(config)
   end

   -- ------------------------------------------------------------------ lantern
   if p.lantern then
      p.lantern.setup({
         default_font = {
            font = config.font,
            font_size = config.font_size,
            line_height = config.line_height,
         },
      })
      p.lantern.rekindle(config)
   end

   -- ------------------------------------------------------------------ chord（Leader の対応表）
   local leader_maps = M.leader_maps(p)
   if p.chord then
      local resize = p.chord.mode('resize_pane', {
         meta = { i = nf.md_arrow_expand_all, txt = 'RESIZE', bg = '#f9e2af' },
         keys = {
            { 'h', act.AdjustPaneSize({ 'Left', 2 }), 'left' },
            { 'j', act.AdjustPaneSize({ 'Down', 2 }), 'down' },
            { 'k', act.AdjustPaneSize({ 'Up', 2 }), 'up' },
            { 'l', act.AdjustPaneSize({ 'Right', 2 }), 'right' },
            { '<ESC>', act.PopKeyTable, 'exit' },
            { 'q', act.PopKeyTable, 'exit' },
         },
      })
      local font = p.chord.mode('resize_font', {
         meta = { i = nf.md_format_size, txt = 'FONT', bg = '#cba6f7' },
         keys = {
            { 'k', act.IncreaseFontSize, 'bigger' },
            { 'j', act.DecreaseFontSize, 'smaller' },
            { 'r', act.ResetFontSize, 'reset' },
            { '<ESC>', act.PopKeyTable, 'exit' },
            { 'q', act.PopKeyTable, 'exit' },
         },
      })
      p.chord.tables(config, { resize, font })
      p.chord.maps(config, leader_maps)
      p.chord.maps(config, {
         resize:activate('<leader>m', 'resize mode'),
         font:activate('<leader>=', 'font size mode'),
      })
      p.chord.command.apply(config) -- Leader Space: コマンドを検索して実行
      p.chord.overlay.apply(config) -- Leader ?: キーの一覧
   else
      -- chord が無いときも同じキーで動くように、ネイティブの形にして足す
      for _, m in ipairs(leader_maps) do
         local key = m[1]:gsub('^<leader>', '')
         table.insert(config.keys, { key = key, mods = 'LEADER', action = m[2] })
      end
   end

   -- ------------------------------------------------------------------ mosaic（ステータスバー）
   if p.mosaic then
      local modules = system.modules()
      modules.awake = awake.module()
      p.mosaic.setup({
         preset = 'powerline',
         position = 'top',
         layout = {
            left = { 'leader', 'chord.mode', 'workspace', 'harbor.session', 'zoomed' },
            center = { 'notice' },
            right = {
               'chord.hints',
               { 'awake', 'sys_cpu', 'sys_ram', 'sys_gpu', 'sys_net', 'domain', 'cwd', 'git', 'clock', 'sys_battery' },
            },
         },
         modules = modules,
         options = {
            clock = { format = '%m/%d %H:%M', variants = { '%H:%M' } },
            cwd = { git_root = true },
         },
         -- タブの見た目は events/tab-title.lua（未読の出力・進捗の表示）
         tabs = false,
      })
      p.mosaic.apply_to_config(config)
      if platform.is_win then
         wezterm.on('update-status', function()
            system.start_sampler()
         end)
      end
   end

   return p
end

---Leader の対応表（chord の形式: { キー, アクション, 説明 }）。プラグインが無いものは飛ばす
function M.leader_maps(p)
   local files = require('glue.files')
   local maps = {
      -- ペイン
      { '<leader>-', act.SplitVertical({ domain = 'CurrentPaneDomain' }), 'split down' },
      { '<leader>\\', act.SplitHorizontal({ domain = 'CurrentPaneDomain' }), 'split right' },
      { '<leader>|', act.SplitHorizontal({ domain = 'CurrentPaneDomain' }), 'split right' },
      { '<leader>z', act.TogglePaneZoomState, 'zoom pane' },
      { '<leader>x', act.CloseCurrentPane({ confirm = true }), 'close pane' },
      { '<leader>p', act.PaneSelect({ alphabet = 'asdfghjkl;' }), 'pick pane' },
      { '<leader>P', act.PaneSelect({ alphabet = 'asdfghjkl;', mode = 'SwapWithActiveKeepFocus' }), 'swap pane' },
      { '<leader>!', act.PaneSelect({ alphabet = 'asdfghjkl;', mode = 'MoveToNewTab' }), 'pane to new tab' },
      -- タブ
      { '<leader>c', act.SpawnTab('CurrentPaneDomain'), 'new tab' },
      { '<leader>n', act.ActivateTabRelative(1), 'next tab' },
      { '<leader>b', act.ActivateTabRelative(-1), 'previous tab' },
      { '<leader>,', act.EmitEvent('tabs.manual-update-tab-title'), 'rename tab' },
      { '<leader><', act.MoveTabRelative(-1), 'move tab left' },
      { '<leader>>', act.MoveTabRelative(1), 'move tab right' },
      -- 起動・ドメイン
      { '<leader>l', act.ShowLauncherArgs({ flags = 'FUZZY|LAUNCH_MENU_ITEMS|DOMAINS' }), 'launcher' },
      -- コピー・検索・選択
      { '<leader>[', act.ActivateCopyMode, 'copy mode' },
      { '<leader>/', act.Search({ CaseInSensitiveString = '' }), 'search' },
      { '<leader>u', act.QuickSelectArgs({
         label = 'open url',
         patterns = { '\\bhttps?://[^\\s<>"\'()]+[)/a-zA-Z0-9-]' },
         action = wezterm.action_callback(function(window, pane)
            local url = window:get_selection_text_for_pane(pane)
            if url and url ~= '' then
               wezterm.open_with(url)
            end
         end),
      }), 'open url' },
      { '<leader>y', act.QuickSelect, 'quick select (copy)' },
      -- OS との連携
      { '<leader>e', files.open_cwd_action(), 'open cwd in file manager' },
      { '<leader>a', awake.toggle_action(), 'keep awake' },
      -- 設定
      { '<leader>R', act.ReloadConfiguration, 'reload config' },
      { '<leader>D', act.ShowDebugOverlay, 'debug overlay' },
      { '<leader>B', wezterm.action_callback(function(window)
         require('utils.backdrops'):toggle_focus(window)
      end), 'toggle background image' },
   }
   if p.harbor then
      vim_list_extend(maps, {
         { '<leader>w', p.harbor.action.pick(), 'workspaces & projects' },
         { '<leader>W', p.harbor.action.workspaces(), 'live workspaces' },
         { '<leader>d', p.harbor.action.domains(), 'domains (WSL/SSH) as workspace' },
         { '<leader>s', p.harbor.action.save(), 'save session' },
         { '<leader>r', p.harbor.action.sessions(), 'restore session' },
         { '<leader>(', p.harbor.action.cycle_prev(), 'previous workspace' },
         { '<leader>)', p.harbor.action.cycle_next(), 'next workspace' },
         { '<leader>q', p.harbor.action.quit(), 'save all & quit' },
      })
   else
      vim_list_extend(maps, {
         { '<leader>w', act.ShowLauncherArgs({ flags = 'FUZZY|WORKSPACES' }), 'workspaces' },
         { '<leader>q', act.QuitApplication, 'quit' },
      })
   end
   if p.lantern then
      vim_list_extend(maps, {
         { '<leader>t', p.lantern.light.colorscheme(), 'color scheme' },
         { '<leader>f', p.lantern.light.font(), 'font' },
         { '<leader>F', p.lantern.light.font_size(), 'font size' },
         { '<leader>o', p.lantern.light.window_opacity(), 'window opacity' },
         { '<leader>g', p.lantern.light.gpu(), 'gpu adapter' },
      })
   end
   return maps
end

return M
