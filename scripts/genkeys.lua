-- keys/lazyvim.json（scripts/genkeys-dump.lua の出力）と scripts/genkeys-map.lua から、次を作る。
--   .config/nvim/lua/vanilla/generated.lua  プラグインなしの Neovim と vscode-neovim のキー
--   .config/vscode/generated-keys.json      VSCodeVim と whichkey の設定
--   keys/coverage.md                        キーごとの対応（Zed は .config/zed/keymap.json にあるか）
-- 使い方: nvim -l scripts/genkeys.lua [--check]   （--check は書かずに、古ければ失敗）
-- 分類していないキーがあると何も書かずに失敗する（LazyVim の更新で増えたキーを取りこぼさない）
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(debug.getinfo(1, "S").source:sub(2))))
local check = vim.tbl_contains(_G.arg or {}, "--check")

local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return (s:gsub("\r\n", "\n"))
end

local keys = vim.json.decode(assert(read(root .. "/keys/lazyvim.json"), "keys/lazyvim.json が無い"), { luanil = { object = true } })
local map = dofile(root .. "/scripts/genkeys-map.lua")

-- そのまま使える: 右辺が文字列で、プラグインを呼ばない
local function portable(rhs)
  if not rhs or rhs == "" then return false end
  for _, p in ipairs({ "MiniPairs", "<Plug>", "Gitsigns", "BufferLine", "Trouble", "<Cmd>Lazy", "<Cmd>Mason" }) do
    if rhs:find(p, 1, true) then return false end
  end
  return not rhs:match("^ %a")
end

local rows, unknown = {}, {}
for _, k in ipairs(keys) do
  local id = k.mode .. " " .. k.lhs
  local e = map[id]
  if not e and portable(k.rhs) then e = { kind = "same" } end
  if not e then
    unknown[#unknown + 1] = id .. "  " .. (k.desc or "")
  else
    rows[#rows + 1] = { mode = k.mode, lhs = k.lhs, desc = k.desc or "", rhs = k.rhs, e = e }
  end
end
if #unknown > 0 then
  io.stderr:write("分類していないキーがある（scripts/genkeys-map.lua に足す）:\n  " .. table.concat(unknown, "\n  ") .. "\n")
  os.exit(1)
end

local lua = {
  "-- scripts/genkeys.lua が作る。手で直さない（直すのは scripts/genkeys-map.lua）。",
  "-- 元のキーと説明は LazyVim（https://github.com/LazyVim/LazyVim、Apache License 2.0）",
  "return function(H)",
  "  return {",
}
local vim_normal, vim_visual, which = {}, {}, {}
for _, r in ipairs(rows) do
  local e = r.e
  local fields = { ("%q"):format(r.mode), ("%q"):format(r.lhs), ("desc = %q"):format(r.desc) }
  local body
  if e.kind == "same" then
    body = ("rhs = %q"):format(r.rhs)
    if r.rhs:match("^v:count") or r.rhs:match("^'[nN][nN]'") or r.rhs:match("^mode%(%)") then body = body .. ", expr = true" end
  elseif e.kind == "sub" then
    if e.vim then body = ("run = function() %s end"):format(e.vim) end
    if e.vsc then body = (body and body .. ", " or "") .. ("vsc = %q"):format(e.vsc) end
  elseif e.kind == "none" and r.lhs:match("^<Space>") then
    body = "missing = true"
  end
  if body then
    lua[#lua + 1] = ("    { %s, %s },"):format(table.concat(fields, ", "), body)
  end
  -- VSCodeVim と whichkey は Space で始まるキーとよく使う移動だけ
  if e.kind == "sub" and e.vsc and (r.mode == "n" or r.mode == "x") and (r.lhs:match("^<Space>") or r.lhs:match("^g") or r.lhs:match("^[%[%]HLK]")) then
    local before = {}
    for tok in r.lhs:gmatch("<[^>]+>") do
      if not r.lhs:match("^<") then break end
      before[#before + 1] = tok == "<Space>" and "<leader>" or tok
    end
    local rest = r.lhs:gsub("<[^>]+>", "")
    for ch in rest:gmatch(".") do before[#before + 1] = ch end
    local list = r.mode == "n" and vim_normal or vim_visual
    list[#list + 1] = { before = before, commands = { e.vsc } }
    local seq = r.lhs:match("^<Space>(.+)$")
    if r.mode == "n" and seq and not seq:find("<", 1, true) then
      local node = which
      for i = 1, #seq do
        local ch = seq:sub(i, i)
        node[ch] = node[ch] or { children = {} }
        if i == #seq then node[ch].cmd, node[ch].name = e.vsc, r.desc else node = node[ch].children end
      end
    end
  end
end
lua[#lua + 1] = "  }"
lua[#lua + 1] = "end"

local function whichkey(node)
  local names = vim.tbl_keys(node)
  table.sort(names)
  local out = {}
  for _, ch in ipairs(names) do
    local n = node[ch]
    if next(n.children) then
      local children = whichkey(n.children)
      if n.cmd then table.insert(children, { key = ch, name = n.name, type = "command", command = n.cmd }) end
      out[#out + 1] = { key = ch, name = "+" .. ch, type = "bindings", bindings = children }
    else
      out[#out + 1] = { key = ch, name = n.name, type = "command", command = n.cmd }
    end
  end
  return out
end

-- JSON はキーの順を決めて書く（vim.json.encode は実行のたびに順が変わる）
local function encode(v)
  if type(v) ~= "table" then return vim.json.encode(v) end
  if vim.islist(v) then return "[" .. table.concat(vim.tbl_map(encode, v), ", ") .. "]" end
  local names = vim.tbl_keys(v)
  table.sort(names)
  return "{" .. table.concat(vim.tbl_map(function(n) return vim.json.encode(n) .. ": " .. encode(v[n]) end, names), ", ") .. "}"
end
local function json_lines(list)
  local out = {}
  for _, v in ipairs(list) do out[#out + 1] = "    " .. encode(v) end
  return "[\n" .. table.concat(out, ",\n") .. "\n  ]"
end
local vscode_json = table.concat({
  "{",
  '  "_comment": "scripts/genkeys.lua が作る。手で直さない",',
  '  "vim.leader": "<space>",',
  '  "vim.normalModeKeyBindingsNonRecursive": ' .. json_lines(vim_normal) .. ",",
  '  "vim.visualModeKeyBindingsNonRecursive": ' .. json_lines(vim_visual) .. ",",
  '  "whichkey.bindings": ' .. json_lines(whichkey(which)),
  "}",
}, "\n") .. "\n"

-- Zed: keymap.json の "space a b" の形と照らす
local zed = read(root .. "/.config/zed/keymap.json") or ""
local function zed_form(lhs)
  local parts = {}
  local i = 1
  while i <= #lhs do
    local tok = lhs:match("^<[^>]+>", i)
    if tok then
      i = i + #tok
      local c = tok:match("^<C%-(.)>$")
      local a = tok:match("^<M%-(.)>$")
      parts[#parts + 1] = tok == "<Space>" and "space" or c and ("ctrl-" .. c:lower()) or a and ("alt-" .. a:lower()) or tok:lower()
    else
      local ch = lhs:sub(i, i)
      i = i + 1
      parts[#parts + 1] = ch:match("%u") and ("shift-" .. ch:lower()) or ch
    end
  end
  return table.concat(parts, " ")
end

local label = { same = "同じ", sub = "代用", builtin = "標準", none = "なし" }
local cover = {
  "# LazyVim のキーの対応（scripts/genkeys.lua が作る）",
  "",
  "Zed は `.config/zed/keymap.json` に同じキーがあるかだけを見る（Zed の Vim の既定にあるキーは「-」になる）。",
  "",
  "| モード | キー | 説明 | 素の Neovim | VS Code | Zed |",
  "|---|---|---|---|---|---|",
}
local function cell(s) return (s:gsub("|", "\\|"):gsub("\n", " ")) end
for _, r in ipairs(rows) do
  local e = r.e
  local nv = e.kind == "sub" and (e.vim and "代用" or "なし") or label[e.kind]
  local vs = e.kind == "sub" and (e.vsc and "代用" or "-") or (e.kind == "none" and "なし" or "標準")
  local z = zed:find('"' .. zed_form(r.lhs) .. '"', 1, true) and "あり" or "-"
  cover[#cover + 1] = ("| %s | `%s` | %s | %s | %s | %s |"):format(r.mode, cell(r.lhs), cell(r.desc), nv, vs, z)
end

local outputs = {
  [root .. "/.config/nvim/lua/vanilla/generated.lua"] = table.concat(lua, "\n") .. "\n",
  [root .. "/.config/vscode/generated-keys.json"] = vscode_json,
  [root .. "/keys/coverage.md"] = table.concat(cover, "\n") .. "\n",
}
local stale = 0
for path, text in pairs(outputs) do
  if read(path) ~= text then
    stale = stale + 1
    if not check then
      vim.fn.mkdir(vim.fs.dirname(path), "p")
      local f = assert(io.open(path, "wb"))
      f:write(text)
      f:close()
    end
  end
end
io.stdout:write(("keys=%d %s=%d\n"):format(#rows, check and "stale" or "written", stale))
if check and stale > 0 then os.exit(1) end
