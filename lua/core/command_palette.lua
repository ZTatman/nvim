-- Command palette: every action in one searchable list, with its shortcut.
--
--   <leader><leader> opens a centered card over the dimmed editor. Recent
--   actions come first, then sections (Find, Code, Git, ...). Each row shows
--   its keys as keycaps, so searching "format" also teaches you ␣ c f.
--
-- Built from your keymaps' descriptions: add a keymap with a desc and it
-- shows up here. Section names come from core/keygroups.lua.

local M = {}

local KEY = "<leader><leader>"
local MAX_RECENT = 5
local STATE_FILE = vim.fn.stdpath "state" .. "/command_palette.json"

-- Built-in maps worth listing, with readable names and a section
-- (their own descs are API names or long sentences)
local BUILTIN = {
  gra = { "Code action", "Code" },
  grn = { "Rename symbol", "Code" },
  grr = { "References", "Code" },
  gri = { "Go to implementation", "Code" },
  grt = { "Go to type definition", "Code" },
  grx = { "Run code lens", "Code" },
  gO = { "Document symbols", "Code" },
  gx = { "Open link under cursor", "General" },
  ["]d"] = { "Next diagnostic", "Navigate" },
  ["[d"] = { "Previous diagnostic", "Navigate" },
  ["]D"] = { "Last diagnostic", "Navigate" },
  ["[D"] = { "First diagnostic", "Navigate" },
  ["<C-W>d"] = { "Show diagnostic under cursor", "Diagnostics" },
  ["<C-W><C-D>"] = false, -- same as <C-W>d
}

-- One icon per section, all drawn in the same grey, so rows scan evenly
local SECTION_ICONS = {
  ["Recent"] = "󰅐", -- clock
  ["Find"] = "󰍉", -- magnify
  ["Code"] = "󰅩", -- code tags
  ["Git"] = "󰊢", -- git
  ["Diagnostics"] = "󰀪", -- alert
  ["Toggle"] = "󰔡", -- switch
  ["History"] = "󰋚", -- history
  ["Live preview"] = "󰈈", -- eye
  ["Yank path"] = "󰆏", -- copy
  ["Utils"] = "󰒓", -- cog
  ["Navigate"] = "󰁔", -- arrow
  ["General"] = "󰘳", -- command
}

M.section_icons = SECTION_ICONS -- (the shortcut sheet uses them too)

-- Shortcut glyphs for keycaps
local GLYPHS = {
  [" "] = "spc", Space = "spc", -- "␣" sat low and read as an underscore
  Tab = "⇥", CR = "↵", Enter = "↵", Esc = "esc",
  BS = "⌫", Bslash = "\\", lt = "<", Up = "↑", Down = "↓", Left = "←", Right = "→",
}
local MODIFIERS = { C = "⌃", S = "⇧", M = "⌥", A = "⌥", D = "⌘" }

--- Split an lhs into keycap labels: " cf" -> { "␣", "c", "f" }, "<C-S-Z>" -> { "⌃", "⇧", "z" }
---@param lhs string
---@return string[]
function M.keycaps(lhs)
  local caps, i = {}, 1
  while i <= #lhs do
    local close = lhs:sub(i, i) == "<" and lhs:find(">", i + 1, true)
    if close then
      local parts = vim.split(lhs:sub(i + 1, close - 1), "-", { plain = true })
      local key = table.remove(parts)
      if key == "" and #parts > 1 then -- <C--> is Ctrl + minus, not two blank caps
        table.remove(parts)
        key = "-"
      end
      for _, mod in ipairs(parts) do table.insert(caps, MODIFIERS[mod] or mod) end
      table.insert(caps, GLYPHS[key] or (#key == 1 and key:lower() or key))
      i = close + 1
    else
      local ch = lhs:sub(i, i)
      table.insert(caps, GLYPHS[ch] or ch)
      i = i + 1
    end
  end
  return caps
end

-- Recents -----------------------------------------------------------------

local function load_recent()
  local ok, data = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(STATE_FILE), "\n")) end)
  return ok and type(data) == "table" and data or {}
end

---@param lhs string
local function remember(lhs)
  local list = vim.tbl_filter(function(k) return k ~= lhs end, load_recent())
  table.insert(list, 1, lhs)
  pcall(vim.fn.writefile, { vim.json.encode(vim.list_slice(list, 1, MAX_RECENT)) }, STATE_FILE)
end

-- Items -------------------------------------------------------------------

--- Section for a key: the longest matching keygroup prefix, else by shape.
---@param lhs string
---@param groups {prefix: string, name: string}[]
local function section(lhs, groups)
  if BUILTIN[lhs] then return BUILTIN[lhs][2] end
  local best
  for _, g in ipairs(groups) do
    if vim.startswith(lhs, g.prefix) and (not best or #g.prefix > #best.prefix) then best = g end
  end
  if best then return best.name end
  if lhs:match "^[%[%]]" then return "Navigate" end
  return "General"
end

---@param lhs string
local function listed(lhs, desc)
  if BUILTIN[lhs] ~= nil then return BUILTIN[lhs] ~= false end
  if not desc or desc == "" or desc:sub(1, 1) == ":" or lhs:match "^<Plug>" then return false end
  -- which-key's own prefix maps (" ", ";", "]", ...) only open its popup
  if vim.startswith(desc, "which-key-trigger") then return false end
  local leader = vim.g.mapleader or "\\"
  return vim.startswith(lhs, leader) or vim.startswith(lhs, ";") or lhs:match "^<[CMD]%-" ~= nil
    or lhs:match "^[%[%]]" ~= nil or lhs == "<Tab>" or lhs == "<S-Tab>"
end

---@param buf integer the buffer the palette was opened from (for buffer-local maps)
---@return snacks.picker.finder.Item[]
function M.items(buf)
  local leader = vim.g.mapleader or "\\"
  local palette_lhs = KEY:gsub("<leader>", leader)

  -- Section order: Recent, the keygroups in their order, Navigate, General
  local groups, order = {}, { Recent = 0 }
  for i, g in ipairs(require "core.keygroups") do
    local name = g[1] == "gr" and "Code" or g.group -- built-in LSP maps join Code
    table.insert(groups, { prefix = g[1]:gsub("<leader>", leader), name = name })
    order[name] = order[name] or i
  end
  order.Navigate, order.General = 100, 101

  -- Buffer-local maps (gitsigns hunks, LSP) override global ones with the same keys
  local maps = {}
  for _, m in ipairs(vim.api.nvim_get_keymap "n") do maps[m.lhs] = m end
  for _, m in ipairs(vim.api.nvim_buf_get_keymap(buf, "n")) do maps[m.lhs] = m end

  local recent = {}
  for i, lhs in ipairs(load_recent()) do recent[lhs] = i end

  local items, seen = {}, {}
  for lhs, m in pairs(maps) do
    local desc = BUILTIN[lhs] and BUILTIN[lhs][1] or m.desc
    if lhs ~= palette_lhs and listed(lhs, m.desc) then
      local group = section(lhs, groups)
      local item = {
        lhs = lhs,
        desc = desc,
        group = group,
        map = m,
        recent = recent[lhs],
        text = desc, -- search the visible name only, so every match can be highlighted
      }
      -- Same action under two keys (<C-W>d and <C-W><C-D>): keep the shorter.
      -- Equal length (␣ca vs gra) breaks on the keys, else the pick changed per run.
      local prev = seen[desc .. group]
      if not prev or #lhs < #prev.lhs or (#lhs == #prev.lhs and lhs < prev.lhs) then
        if prev then prev.drop = true end
        seen[desc .. group] = item
        table.insert(items, item)
      end
    end
  end

  items = vim.tbl_filter(function(it) return not it.drop end, items)
  table.sort(items, function(a, b)
    local ra, rb = a.recent or math.huge, b.recent or math.huge
    if ra ~= rb then return ra < rb end
    local ga, gb = order[a.group] or 99, order[b.group] or 99
    if ga ~= gb then return ga < gb end
    return a.desc:lower() < b.desc:lower()
  end)
  -- Mark where each section starts, for the unsearched list
  local last
  for _, it in ipairs(items) do
    local sec = it.recent and "Recent" or it.group
    it.first = sec ~= last
    last = sec
  end
  return items
end

-- Display -----------------------------------------------------------------

--- Row: section icon, action name, keys on the right.
--- Unsearched, the list is in section order, so the icon marks only the first
--- row of each section (13 identical magnifiers in a row told you nothing).
--- While searching, sections mix, so every row shows its own.
---@param item table
---@param picker? snacks.Picker
function M.format(item, picker)
  local section = item.recent and "Recent" or item.group
  local searching = picker and picker.matcher and not picker.matcher:empty()
  local icon = (searching or item.first) and (SECTION_ICONS[section] or SECTION_ICONS.General) or " "
  local ret = {
    { icon .. "  ", "CmdPaletteIcon" },
    { item.desc },
  }

  local virt = {}
  for _, cap in ipairs(M.keycaps(item.lhs)) do
    virt[#virt + 1] = { " " .. cap .. " ", "UiKeycap" }
    virt[#virt + 1] = { " " }
  end
  ret[#ret + 1] = { col = 0, virt_text = virt, virt_text_pos = "right_align", hl_mode = "combine" }
  return ret
end

-- Ranking ---------------------------------------------------------------
-- Exact matches first, then fuzzy ones. Each tier adds a bonus far larger
-- than any fuzzy score, so snacks' own score only orders within a tier.

local TIER_BONUS = 1e6

--- How directly a query matches an item's name: 5 = starts with it ... 0 = fuzzy only
---@param item table
---@param query string
local function tier(item, query)
  query = vim.trim(query:lower())
  if query == "" then return 0 end
  local name, words = item.desc:lower(), vim.split(query, "%s+")
  if vim.startswith(name, query) then return 5 end
  local function all(test)
    for _, w in ipairs(words) do
      if not test(w) then return false end
    end
    return true
  end
  local function at_word_start(w) return name:find("%f[%w]" .. vim.pesc(w)) ~= nil end
  if all(at_word_start) then return 4 end -- "log" -> Git log, "copy rel" -> Copy relative path
  if all(function(w) return name:find(w, 1, true) ~= nil end) then return 3 end -- "git" -> LazyGit
  return 0
end

local function footer()
  local function cap(k) return { " " .. k .. " ", "UiKeycap" } end
  return {
    { " Navigate ", "CmdPaletteHint" }, cap "↑", { " ", "CmdPaletteHint" }, cap "↓",
    { "    Run ", "CmdPaletteHint" }, cap "↵",
    { "    Close ", "CmdPaletteHint" }, cap "esc", { " ", "CmdPaletteHint" },
  }
end

function M.open()
  Snacks.picker.pick {
    source = "command_palette",
    title = "Commands",
    -- Actions run in the window we came from, as if its keys were pressed there
    -- (by default snacks picks the last file window, so "Close buffer" in a help
    -- split closed the file). From the explorer, another picker or a float,
    -- snacks still falls back to the editor window: their keys are their own.
    main = { file = false },
    -- List the maps of the buffer the keys will run in
    finder = function(_, ctx) return M.items(vim.api.nvim_win_get_buf(ctx.picker.main)) end,
    format = M.format,
    preview = "none",
    sort = { fields = { "score:desc", "idx" } }, -- keep our order when not searching
    matcher = {
      sort_empty = false,
      frecency = false,
      on_match = function(matcher, item)
        item.score = item.score + tier(item, matcher.pattern) * TIER_BONUS
      end,
    },
    layout = {
      preview = false,
      layout = {
        backdrop = 60, -- dim the editor behind the card
        width = 0.45, min_width = 64, max_width = 96,
        height = 0.5, min_height = 12,
        box = "vertical",
        border = "solid",
        title = " {title} ", title_pos = "center",
        footer = footer(), footer_pos = "right",
        { win = "input", height = 1, border = "bottom" },
        { win = "list", border = "none" },
      },
    },
    confirm = function(picker, item)
      picker:norm(function()
        picker:close()
        if not item then return end
        remember(item.lhs)
        -- Back in a snacks terminal, BufEnter restarts terminal mode, which would
        -- type the keys into the shell. Leave it first (noremap: <C-\> is mapped).
        if vim.bo.buftype == "terminal" then vim.api.nvim_feedkeys(vim.keycode "<C-\\><C-N>", "n", false) end
        vim.api.nvim_input(item.lhs) -- run it as if typed, so mappings resolve normally
      end)
    end,
  }
end

local function set_highlights()
  local c = require("core.palette").colors
  if not c.bg then return end
  vim.api.nvim_set_hl(0, "CmdPaletteHint", { fg = c.muted, bg = c.card })
  vim.api.nvim_set_hl(0, "CmdPaletteIcon", { fg = c.muted })
end

function M.setup()
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("core_command_palette", { clear = true }),
    pattern = "PaletteChanged",
    callback = set_highlights,
  })
  set_highlights()
  vim.keymap.set("n", KEY, M.open, { desc = "Command palette" })
end

return M
