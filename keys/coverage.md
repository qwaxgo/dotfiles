# LazyVim のキーの対応（scripts/genkeys.lua が作る）

Zed は `.config/zed/keymap.json` に同じキーがあるかだけを見る（Zed の Vim の既定にあるキーは「-」になる）。

| モード | キー | 説明 | 素の Neovim | VS Code | Zed |
|---|---|---|---|---|---|
| i | `"` | Closeopen action for '""' pair | なし | なし | - |
| i | `'` | Closeopen action for "''" pair | なし | なし | - |
| i | `(` | Open action for "()" pair | なし | なし | - |
| i | `)` | Close action for "()" pair | なし | なし | - |
| i | `,` |  | 同じ | 標準 | - |
| i | `.` |  | 同じ | 標準 | - |
| i | `;` |  | 同じ | 標準 | - |
| i | `<BS>` | MiniPairs <BS> | なし | なし | - |
| i | `<C-B>` | Scroll Backward | なし | なし | - |
| i | `<C-F>` | Scroll Forward | なし | なし | - |
| i | `<C-K>` | Signature Help | 代用 | 代用 | あり |
| i | `<C-S>` | Save File | 同じ | 標準 | - |
| i | `<C-U>` | :help i_CTRL-U-default | 同じ | 標準 | - |
| i | `<C-W>` | :help i_CTRL-W-default | 同じ | 標準 | - |
| i | `<CR>` | MiniPairs <CR> | なし | なし | - |
| i | `<Esc>` | Escape and Clear hlsearch | 代用 | - | - |
| i | `<M-j>` | Move Down | 同じ | 標準 | あり |
| i | `<M-k>` | Move Up | 同じ | 標準 | あり |
| i | `<S-Tab>` | vim.snippet.jump if active, otherwise <S-Tab> | 標準 | 標準 | - |
| i | `<Tab>` | vim.snippet.jump if active, otherwise <Tab> | 標準 | 標準 | - |
| i | `[` | Open action for "[]" pair | なし | なし | - |
| i | `]` | Close action for "[]" pair | なし | なし | - |
| i | ``` | Closeopen action for "``" pair | なし | なし | - |
| i | `{` | Open action for "{}" pair | なし | なし | - |
| i | `}` | Close action for "{}" pair | なし | なし | - |
| n | `%` |  | 標準 | 標準 | - |
| n | `&` | :help &-default | 標準 | 標準 | - |
| n | `,` |  | 標準 | 標準 | - |
| n | `;` |  | 標準 | 標準 | - |
| n | `<Bslash>r` | Run Lua | 代用 | - | - |
| n | `<C-/>` | Terminal (Root Dir) | 代用 | 代用 | あり |
| n | `<C-B>` | Scroll Backward | なし | なし | - |
| n | `<C-Down>` | Decrease Window Height | 代用 | 代用 | - |
| n | `<C-F>` | Scroll Forward | なし | なし | - |
| n | `<C-H>` | Window/pane left | 代用 | 代用 | あり |
| n | `<C-K>` | Window/pane up | 代用 | 代用 | あり |
| n | `<C-L>` | Window/pane right | 代用 | 代用 | あり |
| n | `<C-Left>` | Decrease Window Width | 代用 | 代用 | - |
| n | `<C-Right>` | Increase Window Width | 代用 | 代用 | - |
| n | `<C-S>` | Save File | 同じ | 標準 | - |
| n | `<C-Space>` | Treesitter Incremental Selection | なし | なし | - |
| n | `<C-Up>` | Increase Window Height | 代用 | 代用 | - |
| n | `<C-W><C-D>` | Show diagnostics under the cursor | 標準 | 標準 | - |
| n | `<C-W><Space>` | Window Hydra Mode (which-key) | なし | なし | - |
| n | `<C-W>d` | Show diagnostics under the cursor | 標準 | 標準 | - |
| n | `<C-_>` | which_key_ignore | 代用 | 代用 | - |
| n | `<Down>` | Down | 同じ | 標準 | - |
| n | `<Esc>` | Escape and Clear hlsearch | 代用 | - | - |
| n | `<M-h>` | Resize left | 代用 | 代用 | あり |
| n | `<M-j>` | Resize down | 代用 | 代用 | あり |
| n | `<M-k>` | Resize up | 代用 | 代用 | あり |
| n | `<M-l>` | Resize right | 代用 | 代用 | あり |
| n | `<M-n>` | Next Reference | なし | 代用 | - |
| n | `<M-p>` | Prev Reference | なし | 代用 | - |
| n | `<NL>` | Window/pane down | 代用 | 代用 | - |
| n | `<Space>,` | Buffers | 代用 | 代用 | あり |
| n | `<Space>-` | Split Window Below | 代用 | 代用 | あり |
| n | `<Space>.` | Toggle Scratch Buffer | なし | なし | - |
| n | `<Space>/` | Grep (Root Dir) | 代用 | 代用 | あり |
| n | `<Space>:` | Command History | 代用 | 代用 | - |
| n | `<Space><Bar>` | Split Window Right | 代用 | 代用 | - |
| n | `<Space><Space>` | Find Files (Root Dir) | 代用 | 代用 | あり |
| n | `<Space><Tab><Tab>` | New Tab | 代用 | 代用 | - |
| n | `<Space><Tab>[` | Previous Tab | 代用 | 代用 | - |
| n | `<Space><Tab>]` | Next Tab | 代用 | 代用 | - |
| n | `<Space><Tab>d` | Close Tab | 代用 | 代用 | - |
| n | `<Space><Tab>f` | First Tab | 代用 | 代用 | - |
| n | `<Space><Tab>l` | Last Tab | 代用 | 代用 | - |
| n | `<Space><Tab>o` | Close Other Tabs | 代用 | 代用 | - |
| n | `<Space>?` | Buffer Keymaps (which-key) | 代用 | 代用 | - |
| n | `<Space>E` | Explorer Snacks (cwd) | 代用 | 代用 | - |
| n | `<Space>K` | Keywordprg | 代用 | 代用 | - |
| n | `<Space>L` | LazyVim Changelog | なし | なし | - |
| n | `<Space>S` | Select Scratch Buffer | なし | なし | - |
| n | `<Space>`` | Switch to Other Buffer | 代用 | 代用 | - |
| n | `<Space>bD` | Delete Buffer and Window | 代用 | 代用 | - |
| n | `<Space>bP` | Delete Non-Pinned Buffers | なし | なし | - |
| n | `<Space>bb` | Switch to Other Buffer | 代用 | 代用 | あり |
| n | `<Space>bd` | Delete Buffer | 代用 | 代用 | あり |
| n | `<Space>bi` | Delete Invisible Buffers | なし | なし | - |
| n | `<Space>bj` | Pick Buffer | なし | なし | - |
| n | `<Space>bl` | Delete Buffers to the Left | なし | 代用 | あり |
| n | `<Space>bo` | Delete Other Buffers | 代用 | 代用 | あり |
| n | `<Space>bp` | Toggle Pin | なし | 代用 | あり |
| n | `<Space>br` | Delete Buffers to the Right | なし | 代用 | - |
| n | `<Space>cA` | Source Action | 代用 | 代用 | - |
| n | `<Space>cC` | Refresh & Display Codelens | なし | なし | - |
| n | `<Space>cF` | Format Injected Langs | なし | なし | - |
| n | `<Space>cR` | Rename File | なし | 代用 | - |
| n | `<Space>cS` | LSP references/definitions/... (Trouble) | 代用 | 代用 | - |
| n | `<Space>ca` | Code Action | 代用 | 代用 | あり |
| n | `<Space>cc` | Run Codelens | 代用 | 代用 | - |
| n | `<Space>cd` | Line Diagnostics | 代用 | 代用 | あり |
| n | `<Space>cf` | Format | 代用 | 代用 | あり |
| n | `<Space>cl` | Lsp Info | 代用 | - | あり |
| n | `<Space>cm` | Mason | なし | なし | - |
| n | `<Space>co` | Organize Imports | 代用 | 代用 | あり |
| n | `<Space>cr` | Rename | 代用 | 代用 | あり |
| n | `<Space>cs` | Symbols (Trouble) | 代用 | 代用 | あり |
| n | `<Space>dph` | Toggle Profiler Highlights | なし | なし | - |
| n | `<Space>dpp` | Toggle Profiler | なし | なし | - |
| n | `<Space>dps` | Profiler Scratch Buffer | なし | なし | - |
| n | `<Space>e` | Explorer Snacks (root dir) | 代用 | 代用 | あり |
| n | `<Space>fB` | Buffers (all) | 代用 | 代用 | - |
| n | `<Space>fE` | Explorer Snacks (cwd) | 代用 | 代用 | - |
| n | `<Space>fF` | Find Files (cwd) | 代用 | 代用 | - |
| n | `<Space>fR` | Recent (cwd) | 代用 | 代用 | - |
| n | `<Space>fT` | Terminal (cwd) | 代用 | 代用 | - |
| n | `<Space>fb` | Buffers | 代用 | 代用 | あり |
| n | `<Space>fc` | Find Config File | 代用 | 代用 | - |
| n | `<Space>fe` | Explorer Snacks (root dir) | 代用 | 代用 | - |
| n | `<Space>ff` | Find Files (Root Dir) | 代用 | 代用 | - |
| n | `<Space>fg` | Find Files (git-files) | 代用 | 代用 | - |
| n | `<Space>fn` | New File | 代用 | 代用 | あり |
| n | `<Space>fp` | Projects | なし | 代用 | あり |
| n | `<Space>fr` | Recent | 代用 | 代用 | - |
| n | `<Space>ft` | Terminal (Root Dir) | 代用 | 代用 | - |
| n | `<Space>gB` | Git Browse (open) | なし | なし | - |
| n | `<Space>gD` | Git Diff (origin) | 代用 | 代用 | あり |
| n | `<Space>gG` | Lazygit (cwd) | 代用 | 代用 | あり |
| n | `<Space>gI` | GitHub Issues (all) | なし | なし | - |
| n | `<Space>gL` | Git Log (cwd) | 代用 | 代用 | - |
| n | `<Space>gP` | GitHub Pull Requests (all) | なし | なし | あり |
| n | `<Space>gS` | Git Stash | 代用 | - | - |
| n | `<Space>gY` | Git Browse (copy) | なし | なし | - |
| n | `<Space>gb` | Git Blame Line | 代用 | 代用 | あり |
| n | `<Space>gd` | Git Diff (hunks) | 代用 | 代用 | あり |
| n | `<Space>gf` | Git Current File History | 代用 | 代用 | あり |
| n | `<Space>gg` | Lazygit (Root Dir) | 代用 | 代用 | あり |
| n | `<Space>ghB` | Blame Buffer | なし | なし | - |
| n | `<Space>ghD` | Diff This ~ | なし | なし | - |
| n | `<Space>ghR` | Reset Buffer | なし | なし | - |
| n | `<Space>ghS` | Stage Buffer | 代用 | 代用 | - |
| n | `<Space>ghb` | Blame Line | なし | なし | - |
| n | `<Space>ghd` | Diff This | なし | なし | - |
| n | `<Space>ghp` | Preview Hunk Inline | なし | なし | - |
| n | `<Space>ghr` | Reset Hunk | なし | 代用 | - |
| n | `<Space>ghs` | Stage Hunk | なし | 代用 | - |
| n | `<Space>ghu` | Undo Stage Hunk | なし | なし | - |
| n | `<Space>gi` | GitHub Issues (open) | なし | なし | - |
| n | `<Space>gl` | Git Log | 代用 | 代用 | - |
| n | `<Space>gp` | GitHub Pull Requests (open) | なし | なし | あり |
| n | `<Space>gs` | Git Status | 代用 | 代用 | - |
| n | `<Space>l` | Lazy | なし | なし | - |
| n | `<Space>n` | Notification History | なし | なし | - |
| n | `<Space>qS` | Select Session | なし | なし | - |
| n | `<Space>qd` | Don't Save Current Session | なし | なし | - |
| n | `<Space>ql` | Restore Last Session | なし | なし | - |
| n | `<Space>qq` | Quit All | 代用 | 代用 | - |
| n | `<Space>qs` | Restore Session | なし | なし | - |
| n | `<Space>s"` | Registers | 代用 | - | - |
| n | `<Space>s/` | Search History | 代用 | - | - |
| n | `<Space>sB` | Grep Open Buffers | 代用 | 代用 | - |
| n | `<Space>sC` | Commands | 代用 | 代用 | - |
| n | `<Space>sD` | Buffer Diagnostics | 代用 | 代用 | - |
| n | `<Space>sG` | Grep (cwd) | 代用 | 代用 | - |
| n | `<Space>sH` | Highlights | 代用 | - | - |
| n | `<Space>sM` | Man Pages | 代用 | - | - |
| n | `<Space>sR` | Resume | なし | なし | - |
| n | `<Space>sS` | LSP Workspace Symbols | 代用 | 代用 | あり |
| n | `<Space>sT` | Todo/Fix/Fixme | なし | なし | - |
| n | `<Space>sW` | Visual selection or word (cwd) | 代用 | 代用 | - |
| n | `<Space>sa` | Autocmds | 代用 | - | - |
| n | `<Space>sb` | Buffer Lines | 代用 | 代用 | - |
| n | `<Space>sc` | Command History | 代用 | 代用 | - |
| n | `<Space>sd` | Diagnostics | 代用 | 代用 | - |
| n | `<Space>sg` | Grep (Root Dir) | 代用 | 代用 | あり |
| n | `<Space>sh` | Help Pages | 代用 | - | - |
| n | `<Space>si` | Icons | なし | なし | - |
| n | `<Space>sj` | Jumps | 代用 | - | - |
| n | `<Space>sk` | Keymaps | 代用 | 代用 | - |
| n | `<Space>sl` | Location List | 代用 | - | - |
| n | `<Space>sm` | Marks | 代用 | - | - |
| n | `<Space>sn` | +noice | なし | なし | - |
| n | `<Space>sna` | Noice All | なし | なし | - |
| n | `<Space>snd` | Dismiss All | なし | なし | - |
| n | `<Space>snh` | Noice History | なし | なし | - |
| n | `<Space>snl` | Noice Last Message | なし | なし | - |
| n | `<Space>snt` | Noice Picker (Telescope/FzfLua) | なし | なし | - |
| n | `<Space>sp` | Search for Plugin Spec | なし | なし | - |
| n | `<Space>sq` | Quickfix List | 代用 | 代用 | - |
| n | `<Space>sr` | Search and Replace | 代用 | 代用 | あり |
| n | `<Space>ss` | LSP Symbols | 代用 | 代用 | あり |
| n | `<Space>st` | Todo | なし | なし | - |
| n | `<Space>su` | Undotree | なし | なし | - |
| n | `<Space>sw` | Visual selection or word (Root Dir) | 代用 | 代用 | - |
| n | `<Space>uA` | Toggle Tabline | 代用 | - | - |
| n | `<Space>uC` | Colorschemes | 代用 | 代用 | - |
| n | `<Space>uD` | Toggle Dimming | なし | なし | - |
| n | `<Space>uF` | Toggle Auto Format (Buffer) | なし | なし | - |
| n | `<Space>uG` | Toggle Git Signs | なし | なし | - |
| n | `<Space>uI` | Inspect Tree | 代用 | - | - |
| n | `<Space>uL` | Toggle Relative Number | 代用 | - | - |
| n | `<Space>uS` | Toggle Smooth Scroll | なし | なし | - |
| n | `<Space>uT` | Toggle Treesitter Highlight | 代用 | - | - |
| n | `<Space>uZ` | Toggle Zoom Mode | 代用 | 代用 | - |
| n | `<Space>ua` | Toggle Animations | なし | なし | - |
| n | `<Space>ub` | Toggle Dark Background | 代用 | 代用 | - |
| n | `<Space>uc` | Toggle Conceal Level | 代用 | - | - |
| n | `<Space>ud` | Toggle Diagnostics | 代用 | - | - |
| n | `<Space>uf` | Toggle Auto Format (Global) | なし | なし | - |
| n | `<Space>ug` | Toggle Indent Guides | なし | なし | - |
| n | `<Space>uh` | Toggle Inlay Hints | 代用 | - | あり |
| n | `<Space>ui` | Inspect Pos | 代用 | 代用 | - |
| n | `<Space>ul` | Toggle Line Numbers | 代用 | - | - |
| n | `<Space>un` | Dismiss All Notifications | なし | 代用 | - |
| n | `<Space>up` | Toggle Mini Pairs | なし | なし | - |
| n | `<Space>ur` | Redraw / Clear hlsearch / Diff Update | 同じ | 標準 | - |
| n | `<Space>us` | Toggle Spelling | 代用 | - | - |
| n | `<Space>uw` | Toggle Wrap | 代用 | 代用 | - |
| n | `<Space>uz` | Toggle Zen Mode | なし | 代用 | - |
| n | `<Space>wd` | Delete Window | 代用 | 代用 | あり |
| n | `<Space>wm` | Toggle Zoom Mode | 代用 | 代用 | あり |
| n | `<Space>xL` | Location List (Trouble) | 代用 | - | - |
| n | `<Space>xQ` | Quickfix List (Trouble) | 代用 | 代用 | - |
| n | `<Space>xT` | Todo/Fix/Fixme (Trouble) | なし | なし | - |
| n | `<Space>xX` | Buffer Diagnostics (Trouble) | 代用 | 代用 | - |
| n | `<Space>xl` | Location List | 代用 | - | - |
| n | `<Space>xq` | Quickfix List | 代用 | 代用 | - |
| n | `<Space>xt` | Todo (Trouble) | なし | なし | - |
| n | `<Space>xx` | Diagnostics (Trouble) | 代用 | 代用 | - |
| n | `<Up>` | Up | 同じ | 標準 | - |
| n | `F` |  | 標準 | 標準 | - |
| n | `H` | Prev Buffer | 代用 | 代用 | あり |
| n | `K` | Hover | 代用 | 代用 | - |
| n | `L` | Next Buffer | 代用 | 代用 | あり |
| n | `N` | Prev Search Result | 同じ | 標準 | - |
| n | `S` | Flash Treesitter | なし | なし | あり |
| n | `T` |  | 標準 | 標準 | あり |
| n | `Y` | :help Y-default | 標準 | 標準 | あり |
| n | `[%` |  | 標準 | 標準 | - |
| n | `[<C-L>` | :lpfile | 標準 | 標準 | - |
| n | `[<C-Q>` | :cpfile | 標準 | 標準 | - |
| n | `[<C-T>` | :ptprevious | 標準 | 標準 | - |
| n | `[<Space>` | Add empty line above cursor | 標準 | 標準 | あり |
| n | `[A` | :rewind | 標準 | 標準 | - |
| n | `[B` | Move buffer prev | なし | 代用 | - |
| n | `[D` | Jump to the first diagnostic in the current buffer | 標準 | 標準 | - |
| n | `[H` | First Hunk | なし | なし | - |
| n | `[L` | :lrewind | 標準 | 標準 | - |
| n | `[Q` | :crewind | 標準 | 標準 | - |
| n | `[T` | :trewind | 標準 | 標準 | - |
| n | `[[` | Prev Reference | なし | 代用 | - |
| n | `[a` | :previous | 標準 | 標準 | - |
| n | `[b` | Prev Buffer | 代用 | 代用 | - |
| n | `[d` | Prev Diagnostic | 代用 | 代用 | - |
| n | `[e` | Prev Error | 代用 | 代用 | - |
| n | `[h` | Prev Hunk | 代用 | 代用 | - |
| n | `[l` | :lprevious | 標準 | 標準 | - |
| n | `[q` | Previous Trouble/Quickfix Item | 代用 | 代用 | - |
| n | `[t` | Previous Todo Comment | なし | なし | - |
| n | `[w` | Prev Warning | 代用 | 代用 | - |
| n | `]%` |  | 標準 | 標準 | - |
| n | `]<C-L>` | :lnfile | 標準 | 標準 | - |
| n | `]<C-Q>` | :cnfile | 標準 | 標準 | - |
| n | `]<C-T>` | :ptnext | 標準 | 標準 | - |
| n | `]<Space>` | Add empty line below cursor | 標準 | 標準 | あり |
| n | `]A` | :last | 標準 | 標準 | - |
| n | `]B` | Move buffer next | なし | 代用 | - |
| n | `]D` | Jump to the last diagnostic in the current buffer | 標準 | 標準 | - |
| n | `]H` | Last Hunk | なし | なし | - |
| n | `]L` | :llast | 標準 | 標準 | - |
| n | `]Q` | :clast | 標準 | 標準 | - |
| n | `]T` | :tlast | 標準 | 標準 | - |
| n | `]]` | Next Reference | なし | 代用 | - |
| n | `]a` | :next | 標準 | 標準 | - |
| n | `]b` | Next Buffer | 代用 | 代用 | - |
| n | `]d` | Next Diagnostic | 代用 | 代用 | - |
| n | `]e` | Next Error | 代用 | 代用 | - |
| n | `]h` | Next Hunk | 代用 | 代用 | - |
| n | `]l` | :lnext | 標準 | 標準 | - |
| n | `]q` | Next Trouble/Quickfix Item | 代用 | 代用 | - |
| n | `]t` | Next Todo Comment | なし | なし | - |
| n | `]w` | Next Warning | 代用 | 代用 | - |
| n | `f` |  | 標準 | 標準 | あり |
| n | `g%` |  | 標準 | 標準 | - |
| n | `gD` | Goto Declaration | 代用 | 代用 | あり |
| n | `gI` | Goto Implementation | 代用 | 代用 | - |
| n | `gK` | Signature Help | 代用 | 代用 | - |
| n | `gO` | vim.lsp.buf.document_symbol() | 標準 | 標準 | - |
| n | `g[` | Move to left "around" | なし | なし | - |
| n | `g]` | Move to right "around" | なし | なし | - |
| n | `gai` | C[a]lls Incoming | 代用 | 代用 | - |
| n | `gao` | C[a]lls Outgoing | 代用 | 代用 | - |
| n | `gc` | Toggle comment | 標準 | 標準 | - |
| n | `gcO` | Add Comment Above | 同じ | 標準 | - |
| n | `gcc` | Toggle comment line | 標準 | 標準 | - |
| n | `gco` | Add Comment Below | 同じ | 標準 | - |
| n | `gd` | Goto Definition | 代用 | 代用 | あり |
| n | `gr` | References | 代用 | 代用 | あり |
| n | `gra` | vim.lsp.buf.code_action() | 標準 | 標準 | - |
| n | `gri` | vim.lsp.buf.implementation() | 標準 | 標準 | - |
| n | `grn` | vim.lsp.buf.rename() | 標準 | 標準 | - |
| n | `grr` | vim.lsp.buf.references() | 標準 | 標準 | - |
| n | `grt` | vim.lsp.buf.type_definition() | 標準 | 標準 | - |
| n | `grx` | vim.lsp.codelens.run() | 標準 | 標準 | - |
| n | `gx` | Opens filepath or URI under cursor with the system handler (file explorer, web browser, …) | 標準 | 標準 | あり |
| n | `gy` | Goto T[y]pe Definition | 代用 | 代用 | - |
| n | `j` | Down | 同じ | 標準 | あり |
| n | `k` | Up | 同じ | 標準 | あり |
| n | `n` | Next Search Result | 同じ | 標準 | - |
| n | `s` | Flash | なし | なし | あり |
| n | `t` |  | 標準 | 標準 | あり |
| o | `%` |  | 標準 | 標準 | - |
| o | `,` |  | 標準 | 標準 | - |
| o | `;` |  | 標準 | 標準 | - |
| o | `<C-Space>` | Treesitter Incremental Selection | なし | なし | - |
| o | `F` |  | 標準 | 標準 | - |
| o | `N` | Prev Search Result | 標準 | 標準 | - |
| o | `R` | Treesitter Search | なし | なし | あり |
| o | `S` | Flash Treesitter | なし | なし | あり |
| o | `T` |  | 標準 | 標準 | あり |
| o | `[%` |  | 標準 | 標準 | - |
| o | `]%` |  | 標準 | 標準 | - |
| o | `a` | Around textobject | 標準 | 標準 | あり |
| o | `al` | Around last textobject | なし | なし | - |
| o | `an` | Around next textobject | 標準 | 標準 | - |
| o | `f` |  | 標準 | 標準 | あり |
| o | `g%` |  | 標準 | 標準 | - |
| o | `g[` | Move to left "around" | なし | なし | - |
| o | `g]` | Move to right "around" | なし | なし | - |
| o | `gc` | Comment textobject | 標準 | 標準 | - |
| o | `i` | Inside textobject | 標準 | 標準 | - |
| o | `ih` | GitSigns Select Hunk | なし | なし | - |
| o | `il` | Inside last textobject | なし | なし | - |
| o | `in` | Inside next textobject | 標準 | 標準 | - |
| o | `n` | Next Search Result | 標準 | 標準 | - |
| o | `r` | Remote Flash | なし | なし | あり |
| o | `s` | Flash | なし | なし | あり |
| o | `t` |  | 標準 | 標準 | あり |
| t | `<C-/>` | Terminal (Root Dir) | 代用 | 代用 | あり |
| t | `<C-_>` | which_key_ignore | 代用 | 代用 | - |
| x | `#` | :help v_#-default | 標準 | 標準 | - |
| x | `%` |  | 標準 | 標準 | - |
| x | `*` | :help v_star-default | 標準 | 標準 | - |
| x | `,` |  | 標準 | 標準 | - |
| x | `;` |  | 標準 | 標準 | - |
| x | `<Bslash>r` | Run Lua | 代用 | - | - |
| x | `<C-S>` | Save File | 同じ | 標準 | - |
| x | `<C-Space>` | Treesitter Incremental Selection | なし | なし | - |
| x | `<Down>` | Down | 同じ | 標準 | - |
| x | `<M-j>` | Move Down | 同じ | 標準 | あり |
| x | `<M-k>` | Move Up | 同じ | 標準 | あり |
| x | `<Space>cF` | Format Injected Langs | なし | なし | - |
| x | `<Space>ca` | Code Action | 代用 | 代用 | あり |
| x | `<Space>cc` | Run Codelens | 代用 | 代用 | - |
| x | `<Space>cf` | Format | 代用 | 代用 | あり |
| x | `<Space>gB` | Git Browse (open) | なし | なし | - |
| x | `<Space>gY` | Git Browse (copy) | なし | なし | - |
| x | `<Space>ghr` | Reset Hunk | なし | 代用 | - |
| x | `<Space>ghs` | Stage Hunk | なし | 代用 | - |
| x | `<Space>sW` | Visual selection or word (cwd) | 代用 | 代用 | - |
| x | `<Space>sr` | Search and Replace | 代用 | 代用 | あり |
| x | `<Space>sw` | Visual selection or word (Root Dir) | 代用 | 代用 | - |
| x | `<Up>` | Up | 同じ | 標準 | - |
| x | `<lt>` |  | 同じ | 標準 | - |
| x | `>` |  | 同じ | 標準 | - |
| x | `@` | :help v_@-default | 標準 | 標準 | - |
| x | `F` |  | 標準 | 標準 | - |
| x | `N` | Prev Search Result | 標準 | 標準 | - |
| x | `R` | Treesitter Search | なし | なし | あり |
| x | `S` | Flash Treesitter | なし | なし | あり |
| x | `T` |  | 標準 | 標準 | あり |
| x | `[%` |  | 標準 | 標準 | - |
| x | `[N` | Select previous sibling node | 標準 | 標準 | - |
| x | `[n` | Select previous node | 標準 | 標準 | - |
| x | `]%` |  | 標準 | 標準 | - |
| x | `]N` | Select next sibling node | 標準 | 標準 | - |
| x | `]n` | Select next node | 標準 | 標準 | - |
| x | `a` | Around textobject | 標準 | 標準 | あり |
| x | `a%` |  | 標準 | 標準 | - |
| x | `al` | Around last textobject | なし | なし | - |
| x | `an` | Around next textobject | 標準 | 標準 | - |
| x | `f` |  | 標準 | 標準 | あり |
| x | `g%` |  | 標準 | 標準 | - |
| x | `g[` | Move to left "around" | なし | なし | - |
| x | `g]` | Move to right "around" | なし | なし | - |
| x | `gc` | Toggle comment | 標準 | 標準 | - |
| x | `gra` | vim.lsp.buf.code_action() | 標準 | 標準 | - |
| x | `gx` | Opens filepath or URI under cursor with the system handler (file explorer, web browser, …) | 標準 | 標準 | あり |
| x | `i` | Inside textobject | 標準 | 標準 | - |
| x | `ih` | GitSigns Select Hunk | なし | なし | - |
| x | `il` | Inside last textobject | なし | なし | - |
| x | `in` | Inside next textobject | 標準 | 標準 | - |
| x | `j` | Down | 同じ | 標準 | あり |
| x | `k` | Up | 同じ | 標準 | あり |
| x | `n` | Next Search Result | 標準 | 標準 | - |
| x | `s` | Flash | なし | なし | あり |
| x | `t` |  | 標準 | 標準 | あり |
