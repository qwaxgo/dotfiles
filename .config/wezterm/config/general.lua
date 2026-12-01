-- dotfiles: WezTerm が子プロセスに渡す TERM_PROGRAM・WEZTERM_PANE を WSL の中にも届ける（WSLENV）。
-- Neovim（.config/nvim/lua/config/wezterm.lua）と zsh（.config/zsh/wezterm.zsh）が WezTerm の中かどうかを
-- これで判断する
local wslenv = os.getenv('WSLENV') or ''
for _, v in ipairs({ 'TERM_PROGRAM/u', 'TERM_PROGRAM_VERSION/u', 'WEZTERM_PANE/u' }) do
   if not wslenv:find(v, 1, true) then
      wslenv = wslenv == '' and v or (wslenv .. ':' .. v)
   end
end

---@type Config
return {
   set_environment_variables = { WSLENV = wslenv },

   -- behaviours
   automatically_reload_config = true,
   exit_behavior = 'CloseOnCleanExit', -- if the shell program exited with a successful status
   exit_behavior_messaging = 'Verbose',
   status_update_interval = 1000,
   audible_bell = 'Disabled',

   scrollback_lines = 20000,

   hyperlink_rules = {
      -- Matches: a URL in parens: (URL)
      {
         regex = '\\((\\w+://\\S+)\\)',
         format = '$1',
         highlight = 1,
      },
      -- Matches: a URL in brackets: [URL]
      {
         regex = '\\[(\\w+://\\S+)\\]',
         format = '$1',
         highlight = 1,
      },
      -- Matches: a URL in curly braces: {URL}
      {
         regex = '\\{(\\w+://\\S+)\\}',
         format = '$1',
         highlight = 1,
      },
      -- Matches: a URL in angle brackets: <URL>
      {
         regex = '<(\\w+://\\S+)>',
         format = '$1',
         highlight = 1,
      },
      -- Then handle URLs not wrapped in brackets
      {
         regex = '\\b\\w+://\\S+[)/a-zA-Z0-9-]+',
         format = '$0',
      },
      -- implicit mailto link
      {
         regex = '\\b\\w+@[\\w-]+(\\.[\\w-]+)+\\b',
         format = 'mailto:$0',
      },
   },
}
