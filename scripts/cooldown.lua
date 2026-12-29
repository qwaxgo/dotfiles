-- scripts/cooldown.lua — プラグインやツールを「GitHub に push されてから N 日（既定 7 日）経った版」に固定する。
-- Windows でも Linux でも同じものを Neovim で動かす（Lua・JSON・プロセス起動を Neovim が持っているため）:
--
--   nvim -l scripts/cooldown.lua bump [wezterm|lazy|zsh|releases|vscode|all]   ロックを新しくする（GitHub API）
--   nvim -l scripts/cooldown.lua apply-wezterm                          WezTerm のプラグインをロックどおりに置く
--   nvim -l scripts/cooldown.lua status                                 固定している版と経過日数
--   オプション: --days N（既定 7。環境変数 DOTFILES_COOLDOWN_DAYS）、--dry-run
--
-- 日数の判定はコミットの日付ではなく、GitHub のサーバーが記録した時刻（リポジトリの activity API の
-- push の時刻、リリースの published_at）で行う。コミットの日付は push する人が自由に書けるので、
-- 乗っ取られたリポジトリが古い日付のコミットを push しても素通りしてしまうため。
-- ロックの置き場所:
--   .config/wezterm/plugins-lock.json  WezTerm のプラグイン（WezTerm 自身もこれを読んで固定する）
--   .config/nvim/lazy-lock.json         lazy.nvim（lazy.nvim の形式そのもの）
--   .zsh_plugins.txt                    antidote の preset:<repo> pin:<sha> の行
--   pins/releases.json                  GitHub のリリースから取るもの（HackGen・kanata など）と sha256
-- GitHub API は gh auth token か環境変数 GITHUB_TOKEN を使う（無いと 1 時間 60 回までで、lazy の bump は足りない）。

local uv = vim.uv or vim.loop
local is_win = uv.os_uname().sysname:match("Windows") ~= nil
local sep = is_win and "\\" or "/"
local script_dir = vim.fs.dirname(vim.fs.normalize(debug.getinfo(1, "S").source:sub(2)))
local ROOT = vim.fs.dirname(script_dir)

local opts = { days = tonumber(vim.env.DOTFILES_COOLDOWN_DAYS or "") or 7, dry_run = false }
local positional = {}
do
  local i = 1
  while i <= #_G.arg do
    local a = _G.arg[i]
    if a == "--days" then
      i = i + 1
      opts.days = assert(tonumber(_G.arg[i]), "--days には数を")
    elseif a == "--dry-run" then
      opts.dry_run = true
    else
      positional[#positional + 1] = a
    end
    i = i + 1
  end
end

local NOW = os.time()
local CUTOFF = NOW - opts.days * 86400

-- ---------------------------------------------------------------------------
local function say(fmt, ...)
  io.stdout:write(string.format(fmt, ...) .. "\n")
end
local function warn(fmt, ...)
  io.stderr:write("!! " .. string.format(fmt, ...) .. "\n")
end

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then
    return nil
  end
  local s = f:read("*a")
  f:close()
  return s
end

local function write_file(path, s)
  if opts.dry_run then
    say("  (dry-run) %s は書き換えない", path)
    return
  end
  local tmp = path .. ".tmp"
  local f = assert(io.open(tmp, "wb"))
  f:write(s)
  f:close()
  assert(os.rename(tmp, path) or (os.remove(path) and os.rename(tmp, path)), "書き込めない: " .. path)
end

-- vim.system を同期で。失敗しても止めずに nil, 出力 を返す
local function run(cmd, cwd)
  local ok, res = pcall(function()
    return vim.system(cmd, { text = true, cwd = cwd }):wait()
  end)
  if not ok then
    return nil, tostring(res)
  end
  if res.code ~= 0 then
    return nil, (res.stderr or "") .. (res.stdout or "")
  end
  return (res.stdout:gsub("%s+$", ""))
end

-- 2026-11-22T10:00:00Z -> epoch（UTC）
local function parse_time(s)
  local y, mo, d, h, mi, se = tostring(s):match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
  if not y then
    return nil
  end
  local t = os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = se, isdst = false })
  -- os.time はローカル時刻として解釈するので、UTC とのずれを足し戻す
  local utc = os.time(os.date("!*t", t))
  return t + (t - utc)
end

local function age_days(s)
  local t = parse_time(s)
  return t and math.floor((NOW - t) / 86400) or -1
end

-- ---------------------------------------------------------------------------
-- GitHub API
local token = vim.env.GITHUB_TOKEN
if not token or token == "" then
  token = run({ "gh", "auth", "token" })
end
local curl = is_win and "curl.exe" or "curl"
local api_calls = 0

local function gh_api(path)
  api_calls = api_calls + 1
  local cmd = { curl, "-fsSL", "--retry", "2", "-H", "Accept: application/vnd.github+json",
    "-H", "X-GitHub-Api-Version: 2022-11-28", "-H", "User-Agent: dotfiles-cooldown" }
  if token and token ~= "" then
    vim.list_extend(cmd, { "-H", "Authorization: Bearer " .. token })
  end
  cmd[#cmd + 1] = "https://api.github.com/" .. path
  local out, err = run(cmd)
  if not out then
    return nil, err
  end
  local ok, data = pcall(vim.json.decode, out, { luanil = { object = true, array = true } })
  if not ok then
    return nil, "JSON が読めない: " .. path
  end
  return data
end

-- https://github.com/owner/repo(.git) / owner/repo -> owner/repo
local function slug_of(url)
  local s = url:gsub("%.git$", ""):gsub("/$", "")
  return s:match("github%.com[/:]([^/]+/[^/]+)$") or s:match("^([%w%-_.]+/[%w%-_.]+)$")
end

-- ref（refs/heads/main など）が「CUTOFF の時点で」指していたコミット。
-- activity API はサーバーが記録した push・強制 push・マージの時刻を新しい順に返す。
-- CUTOFF より新しい記録しか無ければ、まだ 7 日経っていない（nil）。記録がひとつも無ければ、その ref は
-- 記録の残る期間より前から動いていないので、今の位置をそのまま使う。
local function aged_sha(slug, ref)
  local acts, err = gh_api(("repos/%s/activity?ref=%s&per_page=100"):format(slug, ref))
  if not acts then
    return nil, err
  end
  local newest
  for _, a in ipairs(acts) do
    if a.activity_type ~= "branch_deletion" then
      newest = newest or a
      local t = parse_time(a.timestamp)
      if t and t <= CUTOFF then
        return a.after, a.timestamp, newest
      end
    end
  end
  if #acts == 0 then
    return "HEAD", nil, nil
  end
  return nil, ("%d 日以内の push しかない（最新 %s）"):format(opts.days, acts[1].timestamp)
end

-- base が head の祖先か（強制 push で消えたコミットに固定しないように）
local function is_ancestor(slug, base, head)
  if base == head then
    return true
  end
  local cmp = gh_api(("repos/%s/compare/%s...%s"):format(slug, base, head))
  return cmp and (cmp.status == "ahead" or cmp.status == "identical")
end

local function head_sha(slug, ref)
  local data = gh_api(("repos/%s/commits/%s"):format(slug, ref))
  return data and data.sha
end

-- 追う対象ごとに、固定してよい { commit, ref, pushed_at } を返す
--   track = "branch": 既定（または branch）のブランチ
--   track = "release": 正式リリース（published_at が CUTOFF より前で、タグもその後に動いていないもの）
local function resolve(slug, track, branch)
  if track == "release" or track == "tag" then
    -- 1 日に何度も出るもの（mason-registry など）もあるので、7 日前に届くまでページを進める
    local rels = {}
    for page = 1, 5 do
      local chunk, err = gh_api(("repos/%s/releases?per_page=100&page=%d"):format(slug, page))
      if not chunk then
        return nil, err
      end
      vim.list_extend(rels, chunk)
      local last = chunk[#chunk]
      if #chunk < 100 or (last and (parse_time(last.published_at) or NOW) <= CUTOFF) then
        break
      end
    end
    for _, r in ipairs(rels) do
      local t = parse_time(r.published_at)
      if not r.draft and not r.prerelease and t and t <= CUTOFF then
        local sha, pushed = aged_sha(slug, "refs/tags/" .. r.tag_name)
        local now_sha = head_sha(slug, r.tag_name)
        if sha == "HEAD" then
          sha = now_sha
        end
        if sha and sha == now_sha then
          return { commit = sha, ref = r.tag_name, pushed_at = pushed or r.published_at, release = r }
        end
        warn("%s: タグ %s が公開後に動いている（%s）ので使わない", slug, r.tag_name, tostring(sha))
      end
    end
    return nil, ("%d 日以上前の正式リリースが無い"):format(opts.days)
  end
  if not branch or branch == "" then
    local repo = gh_api("repos/" .. slug)
    if not repo then
      return nil, "リポジトリの情報が取れない"
    end
    branch = repo.default_branch
  end
  local sha, pushed_or_err = aged_sha(slug, "refs/heads/" .. branch)
  if not sha then
    return nil, pushed_or_err
  end
  local tip = head_sha(slug, branch)
  if sha == "HEAD" then
    sha = tip
  elseif tip and not is_ancestor(slug, sha, tip) then
    return nil, ("%s は今の %s に含まれない（強制 push された）"):format(sha:sub(1, 9), branch)
  end
  return { commit = sha, ref = branch, pushed_at = pushed_or_err }
end

-- ---------------------------------------------------------------------------
-- WezTerm のプラグイン（wezterm.plugin.require と同じ場所・同じ名前で clone する）
local WEZTERM_LOCK = ROOT .. "/.config/wezterm/plugins-lock.json"

local function wezterm_plugins_dir()
  if is_win then
    return (vim.env.APPDATA or (vim.env.USERPROFILE .. "\\AppData\\Roaming")) .. "\\wezterm\\plugins"
  end
  local data = vim.env.XDG_DATA_HOME
  if not data or data == "" then
    data = vim.env.HOME .. "/.local/share"
  end
  return data .. "/wezterm/plugins"
end

-- WezTerm の compute_repo_dir と同じ符号化（/ → sZs、: → sCs、. → sDs）
local function encode_url(url)
  return (url:gsub("[^%w%-_]", function(c)
    if c == "/" or c == "\\" then
      return "sZs"
    elseif c == ":" then
      return "sCs"
    elseif c == "." then
      return "sDs"
    end
    return "u" .. string.byte(c)
  end))
end

local function load_json(path)
  local s = read_file(path)
  if not s then
    return nil
  end
  return vim.json.decode(s, { luanil = { object = true, array = true } })
end

-- 決まった並びで JSON を書く（差分が読みやすいように）
local function to_json(v, indent)
  indent = indent or ""
  local nxt = indent .. "  "
  if type(v) == "table" then
    if vim.islist(v) and #v > 0 then
      local parts = {}
      for _, x in ipairs(v) do
        parts[#parts + 1] = nxt .. to_json(x, nxt)
      end
      return "[\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "]"
    end
    local keys = vim.tbl_keys(v)
    table.sort(keys, function(a, b)
      -- 先に決まった順、残りは名前順
      local order = { _comment = 1, name = 2, url = 3, repo = 4, track = 5, ref = 6, commit = 7, pushed_at = 8 }
      local oa, ob = order[a] or 100, order[b] or 100
      if oa ~= ob then
        return oa < ob
      end
      return tostring(a) < tostring(b)
    end)
    if #keys == 0 then
      return "{}"
    end
    local parts = {}
    for _, k in ipairs(keys) do
      parts[#parts + 1] = nxt .. vim.json.encode(tostring(k)) .. ": " .. to_json(v[k], nxt)
    end
    return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
  end
  return vim.json.encode(v)
end

local function bump_wezterm()
  local lock = assert(load_json(WEZTERM_LOCK), "読めない: " .. WEZTERM_LOCK)
  local changed = 0
  for _, p in ipairs(lock.plugins) do
    local slug = slug_of(p.repo or p.url)
    local res, err
    if p.track == "fixed" then
      -- 手で選んだ版（理由は note）。bump では動かさない
      res, err = nil, "fixed: " .. (p.note or "手で固定")
      if not p.commit or p.commit == "" then
        res = { commit = head_sha(slug, p.ref), ref = p.ref, pushed_at = select(2, aged_sha(slug, "refs/tags/" .. p.ref)) }
      end
    else
      res, err = resolve(slug, p.track or "branch", p.branch)
    end
    if not res then
      warn("wezterm %s: 据え置き（%s）", slug, err)
    elseif res.commit ~= p.commit then
      say("wezterm %s: %s -> %s (%s, %s)", slug, (p.commit or "-"):sub(1, 9), res.commit:sub(1, 9),
        res.ref, res.pushed_at or "古い")
      p.commit, p.ref, p.pushed_at = res.commit, res.ref, res.pushed_at
      changed = changed + 1
    end
  end
  if changed > 0 then
    write_file(WEZTERM_LOCK, to_json(lock) .. "\n")
  end
  say("wezterm: %d 件更新", changed)
end

local function git(args, cwd)
  local cmd = { "git" }
  vim.list_extend(cmd, args)
  return run(cmd, cwd)
end

local function read_head(dir)
  local h = read_file(dir .. sep .. ".git" .. sep .. "HEAD")
  return h and h:gsub("%s+$", "")
end

-- ロックどおりに clone・checkout する（WezTerm の設定も同じことをするが、先に済ませておくと起動が速い）
local function apply_wezterm()
  local lock = assert(load_json(WEZTERM_LOCK), "読めない: " .. WEZTERM_LOCK)
  local root = wezterm_plugins_dir()
  vim.fn.mkdir(root, "p")
  for _, p in ipairs(lock.plugins) do
    local dir = root .. sep .. encode_url(p.url)
    if read_head(dir) == p.commit then
      say("wezterm %s: そのまま", p.url)
    else
      if not uv.fs_stat(dir .. sep .. ".git") then
        local _, err = git({ "clone", "--quiet", "--filter=blob:none", "--no-checkout", p.url, dir })
        if err then
          warn("clone できない %s: %s", p.url, err)
        end
      else
        git({ "fetch", "--quiet", "origin" }, dir)
      end
      local _, err = git({ "-c", "advice.detachedHead=false", "checkout", "--quiet", "--detach", p.commit }, dir)
      if err then
        -- 浅い履歴や消えたブランチ: コミットを名指しで取る
        git({ "fetch", "--quiet", "origin", p.commit }, dir)
        _, err = git({ "-c", "advice.detachedHead=false", "checkout", "--quiet", "--detach", p.commit }, dir)
      end
      if err then
        warn("wezterm %s: %s に切り替えられない: %s", p.url, p.commit, err)
      else
        say("wezterm %s: %s (%s)", p.url, p.commit:sub(1, 9), p.ref or "")
      end
    end
  end
end

-- ---------------------------------------------------------------------------
-- lazy.nvim: lazy-lock.json の commit を、push から N 日経ったものに書き換える。
-- URL は lazy が clone したフォルダの origin から読む（lazy-lock.json に URL は無い）
local LAZY_LOCK = ROOT .. "/.config/nvim/lazy-lock.json"
-- spec で commit を決めているもの（bump しない）。理由はそれぞれの spec に書いてある
local LAZY_FIXED = {
  ["smart-splits.nvim"] = "v2.1.1-final（.config/nvim/lua/plugins/smart-splits.lua）",
}

local function bump_lazy()
  local lock = load_json(LAZY_LOCK)
  if not lock then
    warn("lazy: %s が無い（nvim を一度起動すると lazy.nvim が作る）", LAZY_LOCK)
    return
  end
  local lazy_root = vim.fn.stdpath("data") .. sep .. "lazy"
  local changed = 0
  local names = vim.tbl_keys(lock)
  table.sort(names)
  for _, name in ipairs(names) do
    local e = lock[name]
    local url = git({ "remote", "get-url", "origin" }, lazy_root .. sep .. name)
    local slug = url and slug_of(url)
    if not slug then
      warn("lazy %s: clone が無いか GitHub ではない（据え置き）", name)
    elseif LAZY_FIXED[name] then
      say("lazy %s: 手で固定（%s）", name, LAZY_FIXED[name])
    else
      local res, err = resolve(slug, "branch", e.branch)
      if not res then
        warn("lazy %s: 据え置き（%s）", name, err)
      elseif res.commit ~= e.commit then
        say("lazy %s: %s -> %s (%s)", name, e.commit:sub(1, 9), res.commit:sub(1, 9), res.pushed_at or "古い")
        e.commit = res.commit
        changed = changed + 1
      end
    end
  end
  if changed > 0 then
    -- lazy.nvim と同じ形（1 行 1 プラグイン）で書く
    local lines = { "{" }
    for i, name in ipairs(names) do
      local e = lock[name]
      local fields = { ('"branch": %s'):format(vim.json.encode(e.branch)), ('"commit": %s'):format(vim.json.encode(e.commit)) }
      for k, v in pairs(e) do
        if k ~= "branch" and k ~= "commit" then
          fields[#fields + 1] = ("%s: %s"):format(vim.json.encode(k), vim.json.encode(v))
        end
      end
      lines[#lines + 1] = ("  %s: { %s }%s"):format(vim.json.encode(name), table.concat(fields, ", "), i < #names and "," or "")
    end
    lines[#lines + 1] = "}"
    write_file(LAZY_LOCK, table.concat(lines, "\n") .. "\n")
  end
  say("lazy: %d 件更新（反映は nvim --headless \"+Lazy! restore\" +qa）", changed)
end

-- ---------------------------------------------------------------------------
-- antidote: .zsh_plugins.txt の「preset:<owner/repo> pin:<sha>」を書き換える（無ければ足す）。
-- 同じリポジトリを何行使っても clone は 1 回なので、pin は preset の 1 行で済む
local ZSH_PLUGINS = ROOT .. "/.zsh_plugins.txt"

local function bump_zsh()
  local text = assert(read_file(ZSH_PLUGINS), "読めない: " .. ZSH_PLUGINS)
  local lines = vim.split(text:gsub("\n$", ""), "\n", { plain = true })
  local repos, pins, order = {}, {}, {}
  for i, l in ipairs(lines) do
    local repo, sha = l:match("^preset:(%S+)%s+pin:(%x+)")
    if repo then
      pins[repo] = { line = i, sha = sha }
      -- preset だけの行（kind:defer が使う romkatv/zsh-defer など）も更新する
      if not repos[repo] then
        repos[repo] = true
        order[#order + 1] = repo
      end
    else
      local r = l:match("^([%w%-_.]+/[%w%-_.]+)")
      if r and not repos[r] then
        repos[r] = true
        order[#order + 1] = r
      end
    end
  end
  local changed = 0
  for _, r in ipairs(order) do
    local res, err = resolve(r, "branch")
    local cur = pins[r] and pins[r].sha
    if not res then
      warn("zsh %s: 据え置き（%s）", r, err)
    elseif res.commit ~= cur then
      say("zsh %s: %s -> %s (%s)", r, (cur or "-"):sub(1, 9), res.commit:sub(1, 9), res.pushed_at or "古い")
      local newline = ("preset:%s pin:%s"):format(r, res.commit)
      if pins[r] then
        lines[pins[r].line] = newline
      else
        -- 先頭のコメントの後ろに足す
        local at = 1
        while lines[at] and lines[at]:match("^#") do
          at = at + 1
        end
        table.insert(lines, at, newline)
        for _, p in pairs(pins) do
          if p.line >= at then
            p.line = p.line + 1
          end
        end
        pins[r] = { line = at, sha = res.commit }
      end
      changed = changed + 1
    end
  end
  if changed > 0 then
    write_file(ZSH_PLUGINS, table.concat(lines, "\n") .. "\n")
  end
  say("zsh: %d 件更新", changed)
end

-- ---------------------------------------------------------------------------
-- GitHub のリリースから取るもの。assets はファイル名のパターン（Lua）ごとに、名前・URL・sha256 を記録する。
-- sha256 は GitHub がアップロード時に計算した digest を使い、取るスクリプト側（PowerShell / bash）で照合する
local RELEASES = ROOT .. "/pins/releases.json"

local function sha256_of_url(url)
  local tmp = vim.fn.tempname()
  local _, err = run({ curl, "-fsSL", "-o", tmp, url })
  if err then
    warn("取れない %s: %s", url, err)
    return nil
  end
  local out
  if is_win then
    out = run({ "certutil", "-hashfile", tmp, "SHA256" })
    out = out and out:match("\n(%x[%x ]+)\r?\n") or nil
    out = out and out:gsub("%s", "")
  else
    out = run({ "sha256sum", tmp })
    out = out and out:match("^(%x+)")
  end
  os.remove(tmp)
  return out and out:lower()
end

local function bump_releases()
  local lock = assert(load_json(RELEASES), "読めない: " .. RELEASES)
  local changed = 0
  local names = vim.tbl_keys(lock.tools)
  table.sort(names)
  for _, name in ipairs(names) do
    local t = lock.tools[name]
    local res, err = resolve(t.repo, "release")
    if not res then
      warn("release %s: 据え置き（%s）", name, err)
    elseif res.ref ~= t.tag then
      local assets, missing = {}, {}
      for key, pattern in pairs(t.patterns or {}) do
        local hit
        for _, a in ipairs(res.release.assets or {}) do
          if a.name:match(pattern) then
            hit = a
            break
          end
        end
        if hit and hit.digest and hit.digest:match("^sha256:") then
          assets[key] = { name = hit.name, url = hit.browser_download_url, sha256 = hit.digest:sub(8) }
        elseif hit then
          -- 2025 年より前のリリースは GitHub の digest が無い: 取ってきて自分で計算する
          local sum = sha256_of_url(hit.browser_download_url)
          if sum then
            assets[key] = { name = hit.name, url = hit.browser_download_url, sha256 = sum, sha256_by = "cooldown.lua" }
          else
            missing[#missing + 1] = key .. "（sha256 を計算できない）"
          end
        else
          missing[#missing + 1] = key
        end
      end
      if #missing > 0 then
        warn("release %s %s: アセットが揃わない（%s）。据え置き", name, res.ref, table.concat(missing, ", "))
      else
        say("release %s: %s -> %s (%s)", name, t.tag or "-", res.ref, res.release.published_at)
        t.tag, t.commit, t.published_at, t.assets = res.ref, res.commit, res.release.published_at, assets
        changed = changed + 1
      end
    end
  end
  if changed > 0 then
    write_file(RELEASES, to_json(lock) .. "\n")
  end
  say("releases: %d 件更新", changed)
end

-- ---------------------------------------------------------------------------
-- VS Code の拡張: マーケットプレイスの版のうち、公開（lastUpdated。サーバーの記録）から N 日経った正式版で
-- いちばん新しいもの。Windows（win32-x64）向けか、どの OS でも使える版
local VSCODE_PINS = ROOT .. "/pins/vscode-extensions.json"

local function marketplace(id)
  local body = vim.json.encode({ filters = { { criteria = { { filterType = 7, value = id } } } }, flags = 0x1 + 0x10 })
  local out, err = run({ curl, "-fsSL", "--retry", "2", "-X", "POST", "-H", "Content-Type: application/json",
    "-H", "Accept: application/json;api-version=3.0-preview.1", "-H", "User-Agent: dotfiles-cooldown",
    "--data", body, "https://marketplace.visualstudio.com/_apis/public/gallery/extensionquery" })
  if not out then
    return nil, err
  end
  local ok, data = pcall(vim.json.decode, out, { luanil = { object = true, array = true } })
  local ext = ok and vim.tbl_get(data, "results", 1, "extensions", 1)
  if not ext then
    return nil, "マーケットプレイスに無い"
  end
  return ext
end

local function bump_vscode()
  local lock = assert(load_json(VSCODE_PINS), "読めない: " .. VSCODE_PINS)
  local changed = 0
  local ids = vim.tbl_keys(lock.extensions)
  table.sort(ids)
  for _, id in ipairs(ids) do
    local e = lock.extensions[id]
    local ext, err = marketplace(id)
    local pick, pack = nil, {}
    for _, v in ipairs(ext and ext.versions or {}) do
      local props = {}
      for _, p in ipairs(v.properties or {}) do
        props[p.key] = p.value
      end
      local t = parse_time(v.lastUpdated)
      if props["Microsoft.VisualStudio.Code.PreRelease"] ~= "true" and (not v.targetPlatform or v.targetPlatform == "win32-x64")
        and t and t <= CUTOFF then
        pick = v
        for _, key in ipairs({ "Microsoft.VisualStudio.Code.ExtensionDependencies", "Microsoft.VisualStudio.Code.ExtensionPack" }) do
          for dep in (props[key] or ""):gmatch("[^,]+") do
            pack[#pack + 1] = dep:lower()
          end
        end
        break
      end
    end
    if not pick then
      warn("vscode %s: 据え置き（%s）", id, err or (opts.days .. " 日以上前の正式版が無い"))
    else
      -- 一緒に入る拡張は、許可と版を固定するまで親を入れない（windows/lib/vscode.ps1）
      table.sort(pack)
      for _, dep in ipairs(pack) do
        if not lock.extensions[dep] then
          warn("vscode %s: 一緒に入る %s が pins/vscode-extensions.json に無い（許可を決めて足す）", id, dep)
        end
      end
      if pick.version ~= e.version or not vim.deep_equal(e.pack or {}, pack) then
        say("vscode %s: %s -> %s (%s)", id, e.version or "-", pick.version, pick.lastUpdated)
        e.version, e.published_at = pick.version, pick.lastUpdated
        e.pack = #pack > 0 and pack or nil
        changed = changed + 1
      end
    end
  end
  if changed > 0 then
    write_file(VSCODE_PINS, to_json(lock) .. "\n")
  end
  say("vscode: %d 件更新", changed)
end

-- ---------------------------------------------------------------------------
local function status()
  local function line(kind, name, ref, at)
    say("%-9s %-48s %-24s %s", kind, name, ref or "", at and (age_days(at) .. " 日前") or "")
  end
  local w = load_json(WEZTERM_LOCK)
  for _, p in ipairs(w and w.plugins or {}) do
    line("wezterm", slug_of(p.url), p.ref .. " " .. p.commit:sub(1, 9), p.pushed_at)
  end
  local r = load_json(RELEASES)
  for name, t in pairs(r and r.tools or {}) do
    line("release", name .. " (" .. t.repo .. ")", t.tag, t.published_at)
  end
  local l = load_json(LAZY_LOCK)
  say("lazy      %d 個（.config/nvim/lazy-lock.json）", l and vim.tbl_count(l) or 0)
end

-- ---------------------------------------------------------------------------
local cmd = positional[1] or "status"
if cmd == "bump" then
  if not token or token == "" then
    warn("GitHub のトークンが無い（gh auth login か GITHUB_TOKEN）。API が 1 時間 60 回までになる")
  end
  local what = positional[2] or "all"
  say("bump: push から %d 日以上経った版に（基準 %s UTC）", opts.days, os.date("!%Y-%m-%d %H:%M", CUTOFF))
  if what == "wezterm" or what == "all" then
    bump_wezterm()
  end
  if what == "releases" or what == "all" then
    bump_releases()
  end
  if what == "zsh" or what == "all" then
    bump_zsh()
  end
  if what == "lazy" or what == "all" then
    bump_lazy()
  end
  if what == "vscode" or what == "all" then
    bump_vscode()
  end
  say("GitHub API: %d 回", api_calls)
elseif cmd == "apply-wezterm" then
  apply_wezterm()
elseif cmd == "status" then
  status()
else
  warn("使い方: nvim -l scripts/cooldown.lua bump [wezterm|lazy|zsh|releases|vscode|all] | apply-wezterm | status")
  os.exit(2)
end
