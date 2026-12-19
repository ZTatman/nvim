-- Start screen: a greeting, the folder and date, the files you worked on
-- here most recently (with when), then the quick actions as one quiet row.
-- Rendered by snacks.dashboard (plugins/snacks.lua uses M.sections()).
--
--   Good evening
--   nvim · Saturday, 19 December
--
--   Recent in this project
--    lua/core/statusline.lua               12 min ago  1
--   ...
--
--   f Find file   g Grep   r Recent files   n New file
--   c Config   u Update plugins   m Mason   q Quit

local M = {}

local WIDTH = 60 -- snacks.dashboard's default pane width
local RECENT = 5

local ACTIONS = {
  { key = "f", desc = "Find file", action = ":lua Snacks.picker.files()" },
  { key = "g", desc = "Grep", action = ":lua Snacks.picker.grep()" },
  { key = "r", desc = "Recent files", action = ":lua Snacks.picker.recent()" },
  { key = "n", desc = "New file", action = ":enew" },
  { key = "c", desc = "Config", action = ":lua Snacks.picker.files { cwd = vim.fn.stdpath 'config' }" },
  { key = "u", desc = "Update plugins", action = ":lua vim.pack.update()" },
  { key = "m", desc = "Mason", action = ":Mason" },
  { key = "q", desc = "Quit", action = ":qa" },
}
local PER_ROW = 4

local function greeting()
  local h = tonumber(os.date "%H")
  return h >= 5 and h < 12 and "Good morning" or h >= 12 and h < 18 and "Good afternoon" or "Good evening"
end

--- "just now", "12 min ago", "3 hours ago", "Yesterday", "4 days ago", "2 Nov"
---@param t integer seconds since the epoch
local function ago(t)
  local s = os.time() - t
  if s < 60 then return "just now" end
  if s < 3600 then return ("%d min ago"):format(s / 60) end
  local today = os.time { year = os.date "%Y", month = os.date "%m", day = os.date "%d", hour = 0 }
  if t >= today then
    local h = math.floor(s / 3600)
    return h == 1 and "1 hour ago" or ("%d hours ago"):format(h)
  end
  local days = math.floor((today - t) / 86400) + 1
  if days == 1 then return "Yesterday" end
  if days < 7 then return ("%d days ago"):format(days) end
  return ("%d %s"):format(tonumber(os.date("%d", t)), os.date("%b", t))
end

--- Files under cwd from v:oldfiles, newest edit first. Sorting by the file's
--- own modified time keeps the "ago" column in order and true.
local function recent_files()
  local files = {}
  for file in Snacks.dashboard.oldfiles { filter = { [vim.fs.normalize(vim.fn.getcwd())] = true } } do
    local stat = vim.uv.fs_stat(file)
    if stat and stat.type == "file" then files[#files + 1] = { path = file, mtime = stat.mtime.sec } end
    if #files >= 30 then break end
  end
  table.sort(files, function(a, b) return a.mtime > b.mtime end)
  return vim.list_slice(files, 1, RECENT)
end

--- Pad a list of {text, hl=} pieces to the pane width, `right` flush right
local function row(left, right)
  local used = 0
  for _, t in ipairs(left) do used = used + vim.api.nvim_strwidth(t[1]) end
  for _, t in ipairs(right or {}) do used = used + vim.api.nvim_strwidth(t[1]) end
  local out = vim.list_extend({}, left)
  out[#out + 1] = { (" "):rep(math.max(1, WIDTH - used)) }
  return vim.list_extend(out, right or {})
end

local function file_item(f, key)
  local rel = vim.fn.fnamemodify(f.path, ":.")
  local dir, name = rel:match "^(.*/)([^/]+)$"
  dir, name = dir or "", name or rel
  local when = ago(f.mtime)
  local room = WIDTH - 2 - #when - 5 -- icon, time, key and gaps
  if vim.api.nvim_strwidth(dir .. name) > room then
    dir = vim.fn.pathshorten(dir)
  end
  if vim.api.nvim_strwidth(dir .. name) > room then -- still too long: no folders, trim the name's start
    dir = ""
    while vim.api.nvim_strwidth(name) > room do
      name = "…" .. vim.fn.strcharpart(name, 2)
    end
  end
  local ok, icon, icon_hl = pcall(MiniIcons.get, "file", f.path)
  return {
    key = key,
    action = ":e " .. vim.fn.fnameescape(f.path),
    text = row({
      { (ok and icon or " ") .. " ", hl = ok and icon_hl or "SnacksDashboardIcon" },
      { dir, hl = "SnacksDashboardDir" },
      { name, hl = "SnacksDashboardFile" },
    }, {
      { when, hl = "SnacksDashboardFooter" },
      { "  " .. key, hl = "SnacksDashboardKey" },
    }),
  }
end

--- The dashboard's sections (a snacks "section" may be a function returning items)
function M.sections()
  return {
    function()
      local folder = vim.fn.fnamemodify(vim.fn.getcwd(), ":~:t")
      folder = folder ~= "" and folder or vim.fn.fnamemodify(vim.fn.getcwd(), ":~") -- "/" or "~"
      local date = ("%s, %d %s"):format(os.date "%A", tonumber(os.date "%d"), os.date "%B")
      return {
        { text = row { { greeting(), hl = "SnacksDashboardHeader" } } },
        { text = row { { folder .. " · " .. date, hl = "SnacksDashboardFooter" } }, padding = 2 },
      }
    end,
    function()
      local files = recent_files()
      local items = { { text = row { { "Recent in this project", hl = "SnacksDashboardTitle" } } } }
      if #files == 0 then
        items[2] = { text = row { { "Nothing opened here yet", hl = "SnacksDashboardFooter" } } }
      end
      for i, f in ipairs(files) do
        items[#items + 1] = file_item(f, tostring(i))
      end
      items[#items].padding = 2
      return items
    end,
    function()
      local items = {}
      for first = 1, #ACTIONS, PER_ROW do
        local line = {}
        for i = first, math.min(first + PER_ROW - 1, #ACTIONS) do
          local a = ACTIONS[i]
          if #line > 0 then line[#line + 1] = { "   " } end
          line[#line + 1] = { a.key, hl = "SnacksDashboardKey" }
          line[#line + 1] = { " " .. a.desc, hl = "SnacksDashboardDesc" }
        end
        items[#items + 1] = { text = row(line) }
      end
      -- The keys themselves: hidden items keep their mappings without a line each
      for _, a in ipairs(ACTIONS) do
        items[#items + 1] = { key = a.key, action = a.action, hidden = true }
      end
      return items
    end,
  }
end

return M
