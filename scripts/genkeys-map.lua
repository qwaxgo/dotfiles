-- LazyVim のキーを、プラグインなしの Neovim（vim）と VS Code（vsc）でどうするかの表。ここだけ手で管理する。
-- keys/lazyvim.json に、この表にも「そのまま使える」にも当たらないキーがあると scripts/genkeys.lua は失敗する。
--   sub(modes, lhs, vim, vsc)  代わりの動き。vim は Lua の式（H は lua/vanilla/helpers.lua）か nil、vsc はコマンドの ID か nil
--   builtin(modes, ...)        Neovim に元からある（定義しない）
--   none(modes, ...)           代わりが無い（Space で始まるキーは「使えません」と出す。ほかは元の Vim のまま）
local M = {}

local function each(modes, lhs, entry)
  for mode in modes:gmatch(".") do
    M[mode .. " " .. lhs] = entry
  end
end
local function sub(modes, lhs, vim_, vsc) each(modes, lhs, { kind = "sub", vim = vim_, vsc = vsc }) end
local function builtin(modes, ...)
  for _, lhs in ipairs({ ... }) do each(modes, lhs, { kind = "builtin" }) end
end
local function none(modes, ...)
  for _, lhs in ipairs({ ... }) do each(modes, lhs, { kind = "none" }) end
end
local function cmd(c) return ("vim.cmd(%q)"):format(c) end

-- ウィンドウの移動と大きさ（smart-splits があれば lua/vanilla/init.lua が上書きする）
for key, d in pairs({ ["<C-H>"] = "h", ["<NL>"] = "j", ["<C-K>"] = "k", ["<C-L>"] = "l" }) do
  local dir = ({ h = "Left", j = "Down", k = "Up", l = "Right" })[d]
  sub("n", key, cmd("wincmd " .. d), "workbench.action.navigate" .. dir)
end
sub("n", "<M-h>", cmd("vertical resize -3"), "workbench.action.decreaseViewWidth")
sub("n", "<M-l>", cmd("vertical resize +3"), "workbench.action.increaseViewWidth")
sub("n", "<M-j>", cmd("resize -3"), "workbench.action.decreaseViewHeight")
sub("n", "<M-k>", cmd("resize +3"), "workbench.action.increaseViewHeight")

-- Neovim では右辺がそのまま使えるが、vscode-neovim では VS Code の画面に届かないもの
sub("n", "<Space>-", cmd("split"), "workbench.action.splitEditorDown")
sub("n", "<Space><Bar>", cmd("vsplit"), "workbench.action.splitEditorRight")
sub("n", "<Space>wd", cmd("close"), "workbench.action.closeEditorsAndGroup")
sub("n", "<Space><Tab><Tab>", cmd("tabnew"), "workbench.action.files.newUntitledFile")
sub("n", "<Space><Tab>]", cmd("tabnext"), "workbench.action.nextEditor")
sub("n", "<Space><Tab>[", cmd("tabprevious"), "workbench.action.previousEditor")
sub("n", "<Space><Tab>d", cmd("tabclose"), "workbench.action.closeActiveEditor")
sub("n", "<Space><Tab>o", cmd("tabonly"), "workbench.action.closeOtherEditors")
sub("n", "<Space><Tab>f", cmd("tabfirst"), "workbench.action.openEditorAtIndex1")
sub("n", "<Space><Tab>l", cmd("tablast"), "workbench.action.lastEditorInGroup")
sub("n", "<Space>K", cmd("normal! K"), "editor.action.showHover")
sub("n", "<Space>bD", cmd("bd"), "workbench.action.closeActiveEditor")
sub("n", "<Space>bb", cmd("e #"), "workbench.action.openPreviousRecentlyUsedEditor")
sub("n", "<Space>`", cmd("e #"), "workbench.action.openPreviousRecentlyUsedEditor")
sub("n", "<Space>fn", cmd("enew"), "workbench.action.files.newUntitledFile")
sub("n", "<Space>qq", cmd("qa"), "workbench.action.quit")
sub("n", "<C-Up>", cmd("resize +2"), "workbench.action.increaseViewHeight")
sub("n", "<C-Down>", cmd("resize -2"), "workbench.action.decreaseViewHeight")
sub("n", "<C-Left>", cmd("vertical resize -2"), "workbench.action.decreaseViewWidth")
sub("n", "<C-Right>", cmd("vertical resize +2"), "workbench.action.increaseViewWidth")

-- バッファ
sub("n", "H", cmd("bprevious"), "workbench.action.previousEditor")
sub("n", "L", cmd("bnext"), "workbench.action.nextEditor")
sub("n", "[b", cmd("bprevious"), "workbench.action.previousEditor")
sub("n", "]b", cmd("bnext"), "workbench.action.nextEditor")
sub("n", "[B", nil, "workbench.action.moveEditorLeftInGroup")
sub("n", "]B", nil, "workbench.action.moveEditorRightInGroup")
sub("n", "<Space>,", "H.buffers()", "workbench.action.showAllEditors")
sub("n", "<Space>fb", "H.buffers()", "workbench.action.showAllEditors")
sub("n", "<Space>fB", "H.buffers()", "workbench.action.showAllEditors")
sub("n", "<Space>bd", "H.bufdelete()", "workbench.action.closeActiveEditor")
sub("n", "<Space>bo", "H.bufonly()", "workbench.action.closeOtherEditors")
sub("n", "<Space>bl", nil, "workbench.action.closeEditorsToTheLeft")
sub("n", "<Space>br", nil, "workbench.action.closeEditorsToTheRight")
sub("n", "<Space>bp", nil, "workbench.action.pinEditor")
none("n", "<Space>bP", "<Space>bi", "<Space>bj")

-- ファイルと検索
for _, k in ipairs({ "<Space><Space>", "<Space>ff", "<Space>fF", "<Space>fg" }) do
  sub("n", k, "H.files()", "workbench.action.quickOpen")
end
sub("n", "<Space>fc", "H.files(vim.fn.stdpath('config'))", "workbench.action.openSettingsJson")
for _, k in ipairs({ "<Space>fr", "<Space>fR" }) do sub("n", k, "H.recent()", "workbench.action.openRecent") end
sub("n", "<Space>fp", nil, "workbench.action.openRecent")
for _, k in ipairs({ "<Space>/", "<Space>sg", "<Space>sG" }) do sub("n", k, "H.grep()", "workbench.action.findInFiles") end
for _, k in ipairs({ "<Space>sw", "<Space>sW" }) do sub("nx", k, "H.grep(vim.fn.expand('<cword>'))", "workbench.action.findInFiles") end
sub("nx", "<Space>sr", "H.replace()", "workbench.action.replaceInFiles")
sub("n", "<Space>sb", "H.feed(':g//#<Left><Left>')", "actions.find")
sub("n", "<Space>sB", "H.feed(':bufdo vimgrepadd // %<Left><Left><Left>')", "workbench.action.findInFiles")
for _, k in ipairs({ "<Space>e", "<Space>fe", "<Space>E", "<Space>fE" }) do
  sub("n", k, cmd("Lexplore"), "workbench.view.explorer")
end
sub("n", "<Space>:", "H.feed('q:')", "workbench.action.showCommands")
sub("n", "<Space>sc", "H.feed('q:')", "workbench.action.showCommands")
sub("n", "<Space>sC", cmd("command"), "workbench.action.showCommands")
sub("n", "<Space>s/", "H.feed('q/')", nil)
sub("n", "<Space>s\"", cmd("registers"), nil)
sub("n", "<Space>sa", cmd("autocmd"), nil)
sub("n", "<Space>sh", "H.feed(':help ')", nil)
sub("n", "<Space>sM", "H.feed(':Man ')", nil)
sub("n", "<Space>sH", cmd("highlight"), nil)
sub("n", "<Space>sj", cmd("jumps"), nil)
sub("n", "<Space>sk", cmd("map"), "workbench.action.openGlobalKeybindings")
sub("n", "<Space>?", cmd("map"), "whichkey.show")
sub("n", "<Space>sm", cmd("marks"), nil)
sub("n", "<Space>uC", "H.feed(':colorscheme <C-d>')", "workbench.action.selectTheme")

-- quickfix・location・診断
for _, k in ipairs({ "<Space>xq", "<Space>sq", "<Space>xQ" }) do sub("n", k, cmd("copen"), "workbench.actions.view.problems") end
for _, k in ipairs({ "<Space>xl", "<Space>sl", "<Space>xL" }) do sub("n", k, cmd("lopen"), nil) end
for _, k in ipairs({ "<Space>xx", "<Space>sd" }) do sub("n", k, "H.diagnostics()", "workbench.actions.view.problems") end
for _, k in ipairs({ "<Space>xX", "<Space>sD" }) do sub("n", k, "H.diagnostics(0)", "workbench.actions.view.problems") end
sub("n", "<Space>cd", "vim.diagnostic.open_float()", "editor.action.showHover")
sub("n", "]d", "vim.diagnostic.jump({count=1,float=true})", "editor.action.marker.next")
sub("n", "[d", "vim.diagnostic.jump({count=-1,float=true})", "editor.action.marker.prev")
sub("n", "]e", "vim.diagnostic.jump({count=1,severity=1,float=true})", "editor.action.marker.next")
sub("n", "[e", "vim.diagnostic.jump({count=-1,severity=1,float=true})", "editor.action.marker.prev")
sub("n", "]w", "vim.diagnostic.jump({count=1,severity=2,float=true})", "editor.action.marker.next")
sub("n", "[w", "vim.diagnostic.jump({count=-1,severity=2,float=true})", "editor.action.marker.prev")
sub("n", "]q", cmd("cnext"), "editor.action.marker.nextInFiles")
sub("n", "[q", cmd("cprevious"), "editor.action.marker.prevInFiles")

-- LSP（言語サーバーは自分で入れたものだけ。無ければ何も起きない）
sub("n", "gd", "vim.lsp.buf.definition()", "editor.action.revealDefinition")
sub("n", "gD", "vim.lsp.buf.declaration()", "editor.action.revealDeclaration")
sub("n", "gr", "vim.lsp.buf.references()", "editor.action.goToReferences")
sub("n", "gI", "vim.lsp.buf.implementation()", "editor.action.goToImplementation")
sub("n", "gy", "vim.lsp.buf.type_definition()", "editor.action.goToTypeDefinition")
sub("n", "K", "vim.lsp.buf.hover()", "editor.action.showHover")
sub("n", "gK", "vim.lsp.buf.signature_help()", "editor.action.triggerParameterHints")
sub("i", "<C-K>", "vim.lsp.buf.signature_help()", "editor.action.triggerParameterHints")
sub("n", "gai", "vim.lsp.buf.incoming_calls()", "references-view.showIncomingCalls")
sub("n", "gao", "vim.lsp.buf.outgoing_calls()", "references-view.showOutgoingCalls")
sub("nx", "<Space>ca", "vim.lsp.buf.code_action()", "editor.action.quickFix")
sub("n", "<Space>cA", "vim.lsp.buf.code_action({context={only={'source'},diagnostics={}}})", "editor.action.sourceAction")
sub("n", "<Space>co", "vim.lsp.buf.code_action({apply=true,context={only={'source.organizeImports'},diagnostics={}}})", "editor.action.organizeImports")
sub("n", "<Space>cr", "vim.lsp.buf.rename()", "editor.action.rename")
sub("n", "<Space>cR", nil, "renameFile")
sub("nx", "<Space>cf", "vim.lsp.buf.format({async=true})", "editor.action.formatDocument")
sub("nx", "<Space>cc", "vim.lsp.codelens.run()", "codelens.showLensesInCurrentLine")
sub("n", "<Space>cl", cmd("checkhealth vim.lsp"), nil)
sub("n", "<Space>cs", "vim.lsp.buf.document_symbol()", "workbench.action.gotoSymbol")
sub("n", "<Space>ss", "vim.lsp.buf.document_symbol()", "workbench.action.gotoSymbol")
sub("n", "<Space>sS", "vim.lsp.buf.workspace_symbol()", "workbench.action.showAllSymbols")
sub("n", "<Space>cS", "vim.lsp.buf.references()", "references-view.findReferences")
sub("n", "]]", nil, "editor.action.wordHighlight.next")
sub("n", "[[", nil, "editor.action.wordHighlight.prev")
sub("n", "<M-n>", nil, "editor.action.wordHighlight.next")
sub("n", "<M-p>", nil, "editor.action.wordHighlight.prev")

-- git
sub("n", "<Space>gg", "H.lazygit()", "workbench.view.scm")
sub("n", "<Space>gG", "H.lazygit()", "workbench.view.scm")
sub("n", "<Space>gs", "H.git('status')", "workbench.view.scm")
sub("n", "<Space>gl", "H.git('log --oneline -100')", "workbench.view.scm")
sub("n", "<Space>gL", "H.git('log --oneline -100')", "workbench.view.scm")
sub("n", "<Space>gd", "H.git('diff')", "git.openChange")
sub("n", "<Space>gD", "H.git('diff origin')", "git.openChange")
sub("n", "<Space>gS", "H.git('stash list')", nil)
sub("n", "<Space>gf", "H.git('log --oneline -100 -- ' .. vim.fn.shellescape(vim.fn.expand('%')))", "timeline.focus")
sub("n", "<Space>gb", "H.git('blame -L ' .. vim.fn.line('.') .. ',+1 -- ' .. vim.fn.shellescape(vim.fn.expand('%')))", "git.blame.toggleEditorDecoration")
sub("nx", "<Space>ghs", nil, "git.stageSelectedRanges")
sub("nx", "<Space>ghr", nil, "git.revertSelectedRanges")
sub("n", "<Space>ghS", "H.git('add -- ' .. vim.fn.shellescape(vim.fn.expand('%')))", "git.stage")
sub("n", "]h", cmd("normal! ]c"), "workbench.action.editor.nextChange")
sub("n", "[h", cmd("normal! [c"), "workbench.action.editor.previousChange")
none("nx", "<Space>gB", "<Space>gY")
none("n", "<Space>gI", "<Space>gP", "<Space>gi", "<Space>gp", "<Space>ghB", "<Space>ghD", "<Space>ghR", "<Space>ghb",
  "<Space>ghd", "<Space>ghp", "<Space>ghu", "]H", "[H")
none("ox", "ih")

-- 端末
for _, k in ipairs({ "<Space>ft", "<Space>fT" }) do sub("n", k, "H.terminal()", "workbench.action.terminal.toggleTerminal") end
sub("nt", "<C-/>", "H.terminal()", "workbench.action.terminal.toggleTerminal")
sub("nt", "<C-_>", "H.terminal()", "workbench.action.terminal.toggleTerminal")

-- 表示の切り替え
sub("n", "<Space>uw", "vim.wo.wrap = not vim.wo.wrap", "editor.action.toggleWordWrap")
sub("n", "<Space>us", "vim.wo.spell = not vim.wo.spell", nil)
sub("n", "<Space>ul", "vim.wo.number = not vim.wo.number", nil)
sub("n", "<Space>uL", "vim.wo.relativenumber = not vim.wo.relativenumber", nil)
sub("n", "<Space>ud", "vim.diagnostic.enable(not vim.diagnostic.is_enabled())", nil)
sub("n", "<Space>uh", "vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())", nil)
sub("n", "<Space>ub", "vim.o.background = vim.o.background == 'dark' and 'light' or 'dark'", "workbench.action.toggleLightDarkThemes")
sub("n", "<Space>uc", "vim.wo.conceallevel = vim.wo.conceallevel == 0 and 2 or 0", nil)
sub("n", "<Space>uT", "if vim.b.ts_highlight then vim.treesitter.stop() else pcall(vim.treesitter.start) end", nil)
sub("n", "<Space>ui", "vim.show_pos()", "editor.action.inspectTMScopes")
sub("n", "<Space>uI", "vim.treesitter.inspect_tree()", nil)
sub("n", "<Space>uA", "vim.o.showtabline = vim.o.showtabline == 0 and 2 or 0", nil)
sub("n", "<Space>uz", nil, "workbench.action.toggleZenMode")
for _, k in ipairs({ "<Space>uZ", "<Space>wm" }) do sub("n", k, cmd("wincmd _ | wincmd |"), "workbench.action.toggleMaximizeEditorGroup") end
sub("n", "<Space>un", nil, "notifications.clearAll")
none("n", "<Space>ua", "<Space>uD", "<Space>uF", "<Space>uf", "<Space>uG", "<Space>ug", "<Space>uS", "<Space>up")

-- セッション・その他
sub("n", "<Space>L", nil, nil)
none("n", "<Space>L", "<Space>.", "<Space>S", "<Space>dph", "<Space>dpp", "<Space>dps", "<Space>n", "<Space>qS",
  "<Space>qd", "<Space>ql", "<Space>qs", "<Space>sR", "<Space>sT", "<Space>st", "<Space>si", "<Space>sn",
  "<Space>sna", "<Space>snd", "<Space>snh", "<Space>snl", "<Space>snt", "<Space>sp", "<Space>su", "<Space>cF",
  "<Space>cC", "<Space>cm", "<Space>l", "<Space>xT", "<Space>xt")
none("x", "<Space>cF")
none("n", "]t", "[t")
sub("n", "<Bslash>r", cmd("source %"), nil)
sub("x", "<Bslash>r", "H.feed(':lua<CR>')", nil)
sub("n", "<Esc>", cmd("nohlsearch"), nil)
sub("i", "<Esc>", "vim.cmd('nohlsearch'); H.feed('<Esc>')", nil)

-- Neovim に元からある
builtin("n", "&", "%", "[%", "]%", "g%", "<C-W>d", "<C-W><C-D>", "[<C-L>", "]<C-L>", "[<C-Q>", "]<C-Q>", "[<C-T>",
  "]<C-T>", "[<Space>", "]<Space>", "[A", "]A", "[a", "]a", "[D", "]D", "[L", "]L", "[l", "]l", "[Q", "]Q", "[T",
  "]T", "gO", "gc", "gcc", "gra", "gri", "grn", "grr", "grt", "grx", "gx", "Y", "f", "F", "t", "T", ",", ";")
builtin("i", "<Tab>", "<S-Tab>")
builtin("x", "#", "*", "@", "%", "[%", "]%", "g%", "a%", "gc", "gra", "gx", "an", "in", "a", "i", "[n", "]n", "[N",
  "]N", "f", "F", "t", "T", ",", ";", "N", "n")
builtin("o", "%", "[%", "]%", "g%", "gc", "a", "i", "an", "in", "f", "F", "t", "T", ",", ";", "N", "n")

-- プラグインだけの動き（元の Vim のキーは残る）
none("n", "<C-B>", "<C-F>", "<C-Space>", "<C-W><Space>", "s", "S", "g[", "g]")
none("x", "<C-Space>", "R", "S", "s", "al", "il", "g[", "g]")
none("o", "<C-Space>", "R", "S", "r", "s", "al", "il", "g[", "g]")
none("i", "<C-B>", "<C-F>", "\"", "'", "(", ")", "[", "]", "`", "{", "}", "<BS>", "<CR>")

return M
