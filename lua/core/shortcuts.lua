-- Shortcut sheet: everything this editor can do, on one calm card.
--
--   <leader>? opens a centered card over the dimmed editor: sections (Find,
--   Code, Git, ...) in columns, each action with its keys as keycaps. Where
--   which-key answers "what comes after this key", this answers "what can
--   this editor do".
--
-- Same source as the command palette (core/command_palette.lua): your
-- keymaps' descriptions, sectioned by core/keygroups.lua, so it never goes
-- out of date and nothing is listed twice.

local M = {}

local MAX_COL = 44 -- widest a column gets; longer names end in "…"
local GAP = 5 -- between columns

--- Keycaps as text with their highlight ranges (byte offsets from `start`)
---@param lhs string
---@param start integer
---@return string text, {[1]: integer, [2]: integer}[] ranges
local function caps_text(lhs, start)
  local text, ranges = "", {}
  for i, cap in ipairs(require("core.command_palette").keycaps(lhs)) do
    if i > 1 then text = text .. " " end
    local from = start + #text
    text = text .. " " .. cap .. " "
    ranges[#ranges + 1] = { from, start + #text }
  end
  return text, ranges
end

--- Actions grouped into sections, in the palette's section order
---@param buf integer
---@return {name: string, items: table[]}[]
local function sections(buf)
  local list, by_name = {}, {}
  for _, it in ipairs(require("core.command_palette").items(buf)) do
    local sec = by_name[it.group]
    if not sec then
      sec = { name = it.group, items = {} }
      by_name[it.group] = sec
      list[#list + 1] = sec
    end
    table.insert(sec.items, it)
  end
  -- items() puts recents first, which shuffles the section order: restore it
  local order = {}
  for i, g in ipairs(require "core.keygroups") do
    local name = g[1] == "gr" and "Code" or g.group
    order[name] = order[name] or i
  end
  order.Navigate, order.General = 100, 101
  table.sort(list, function(a, b) return (order[a.name] or 99) < (order[b.name] or 99) end)
  for _, sec in ipairs(list) do
    table.sort(sec.items, function(a, b) return a.desc:lower() < b.desc:lower() end)
  end
  return list
end

--- Flow rows into columns of about equal height, like a newspaper: a
--- section may continue in the next column, under its header again
---@param rows {header?: string, item?: table}[] headers, items and blank separators
---@param ncols integer
local function flow(rows, ncols)
  local target = math.ceil(#rows / ncols)
  local cols, current = {}, nil
  local function new_col() current = {}; cols[#cols + 1] = current end
  new_col()
  for i, row in ipairs(rows) do
    local full = #current >= target and #cols < ncols
    -- never leave a header (or a header and one item) at the bottom
    local orphan = #cols < ncols and #current >= target - 1 and row.header
    if full or orphan then
      new_col()
      if row.blank then goto continue end -- don't start a column with a gap
      if row.item then current[1] = { header = row.section, cont = true } end
    end
    current[#current + 1] = row
    ::continue::
  end
  return cols
end

function M.open()
  local src = vim.api.nvim_get_current_buf()
  local secs = sections(src)

  -- Column width: the widest name plus its keys, capped
  local colw = 0
  for _, s in ipairs(secs) do
    for _, it in ipairs(s.items) do
      local keys = caps_text(it.lhs, 0)
      colw = math.max(colw, vim.api.nvim_strwidth(it.desc) + 3 + vim.api.nvim_strwidth(keys))
    end
  end
  colw = math.min(colw, MAX_COL)
  local ncols = math.max(1, math.min(3, math.floor((vim.o.columns - 8 + GAP) / (colw + GAP))))
  local flat = {}
  for i, sec in ipairs(secs) do
    if i > 1 then flat[#flat + 1] = { blank = true } end
    flat[#flat + 1] = { header = sec.name }
    for _, it in ipairs(sec.items) do flat[#flat + 1] = { item = it, section = sec.name } end
  end
  local cols = flow(flat, ncols)

  -- Lay each column out as cells: { text, highlights }
  local icons = require("core.command_palette").section_icons
  local cells = {} ---@type {text: string, hls: table[]}[][]
  for c, col in ipairs(cols) do
    cells[c] = {}
    for _, row in ipairs(col) do
      local cell = { text = "", hls = {} }
      if row.header then
        local icon = (icons[row.header] or icons.General) .. "  "
        cell.text = icon .. row.header
        cell.hls = { { 0, #icon, "CmdPaletteIcon" }, { #icon, #cell.text, row.cont and "CmdPaletteHint" or "ShortcutSheetHeader" } }
      elseif row.item then
        local it = row.item
        local keys = caps_text(it.lhs, 0)
        local room = colw - vim.api.nvim_strwidth(keys) - 3
        local desc = it.desc
        if vim.api.nvim_strwidth(desc) > room then
          desc = vim.fn.strcharpart(desc, 0, room - 1) .. "…"
        end
        local text = desc .. (" "):rep(colw - vim.api.nvim_strwidth(desc) - vim.api.nvim_strwidth(keys))
        local _, ranges = caps_text(it.lhs, #text)
        cell.text = text .. keys
        for _, r in ipairs(ranges) do cell.hls[#cell.hls + 1] = { r[1], r[2], "UiKeycap" } end
      end
      table.insert(cells[c], cell)
    end
  end

  -- Join the columns row by row
  local rows = 0
  for _, col in ipairs(cells) do rows = math.max(rows, #col) end
  local lines, marks = {}, {}
  for r = 1, rows do
    local line = " "
    for c = 1, #cells do
      local cell = cells[c][r] or { text = "", hls = {} }
      local start = #line
      for _, h in ipairs(cell.hls) do marks[#marks + 1] = { r - 1, start + h[1], start + h[2], h[3] } end
      line = line .. cell.text
      if c < #cells then line = line .. (" "):rep(colw - vim.api.nvim_strwidth(cell.text) + GAP) end
    end
    lines[r] = line
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  local ns = vim.api.nvim_create_namespace "core_shortcuts"
  for _, m in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
  end
  vim.bo[buf].modifiable = false

  local function cap(k) return { " " .. k .. " ", "UiKeycap" } end
  -- The palette's own keys, so the hint stays right if they change
  local palette_keys = {}
  for i, k in ipairs(require("core.command_palette").keycaps(vim.g.mapleader .. vim.g.mapleader)) do
    if i > 1 then palette_keys[#palette_keys + 1] = { " ", "CmdPaletteHint" } end
    palette_keys[#palette_keys + 1] = cap(k)
  end
  local width = ncols * colw + (ncols - 1) * GAP + 2
  local height = math.min(rows, vim.o.lines - 8)
  local hints = { { " Search ", "CmdPaletteHint" } }
  vim.list_extend(hints, palette_keys)
  if rows > height then -- more than fits: say it scrolls
    vim.list_extend(hints, { { "    Scroll ", "CmdPaletteHint" }, cap "j", { " ", "CmdPaletteHint" }, cap "k" })
  end
  vim.list_extend(hints, { { "    Close ", "CmdPaletteHint" }, cap "esc", { " ", "CmdPaletteHint" } })
  Snacks.win {
    buf = buf,
    position = "float",
    width = width,
    height = height,
    border = "solid",
    backdrop = 60, -- dim the editor behind the card, like the palette
    title = " Keyboard shortcuts ",
    title_pos = "center",
    footer = hints,
    footer_pos = "right",
    minimal = true,
    bo = { filetype = "shortcut_sheet" },
    wo = { cursorline = false, wrap = false, winhighlight = "Normal:NormalFloat" },
    keys = { q = "close", ["<esc>"] = "close", ["?"] = "close" },
  }
end

local function set_highlights()
  local c = require("core.palette").colors
  if not c.bg then return end
  vim.api.nvim_set_hl(0, "ShortcutSheetHeader", { fg = c.fg, bold = true })
end

function M.setup()
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("core_shortcuts", { clear = true }),
    pattern = "PaletteChanged",
    callback = set_highlights,
  })
  set_highlights()
  vim.keymap.set("n", "<leader>?", M.open, { desc = "Keyboard shortcuts" })
end

return M
