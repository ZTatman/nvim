-- Design tokens derived from whatever colorscheme is active. :h nvim_get_hl()
-- Every UI piece (floats, menus, splits, winbar, statusline) reads
-- these, so any theme keeps the same calm structure. Re-runs on :colorscheme.
--
--   bg      surface 0  the editor background
--   card    surface 1  floats, completion menu, picker, notifications
--   raised  surface 2  selection inside a card, keycaps
--   muted              secondary text: paths, hints, counts
--   accent             the one bright colour: current item, matches
--
-- Usage: local c = require("core.palette").colors   (c.card, c.muted, ...)
-- Other modules can rebuild on change with:  autocmd User PaletteChanged

local M = {}

---@class Palette
---@field bg integer
---@field fg integer
---@field card integer
---@field raised integer
---@field muted integer
---@field accent integer
---@field inactive integer? background of unfocused windows (nil if the theme is transparent)
---@field dark boolean
M.colors = {}

--- Blend two 0xRRGGBB colours: t = 0 returns a, t = 1 returns b.
---@param a integer
---@param b integer
---@param t number
---@return integer
function M.mix(a, b, t)
  local out = 0
  for _, shift in ipairs { 16, 8, 0 } do
    local ca = bit.band(bit.rshift(a, shift), 0xff) -- bit: LuaJIT's bitwise library
    local cb = bit.band(bit.rshift(b, shift), 0xff)
    out = bit.bor(out, bit.lshift(math.floor(ca + (cb - ca) * t + 0.5), shift))
  end
  return out
end

---@param name string highlight group
---@param attr "fg"|"bg"
---@return integer?
local function color_of(name, attr)
  return vim.api.nvim_get_hl(0, { name = name, link = false })[attr]
end

--- Read the theme and compute the tokens.
---@return Palette
local function derive()
  local dark = vim.o.background == "dark"
  local theme_bg = color_of("Normal", "bg") -- nil when the theme is transparent
  local bg = theme_bg or (dark and 0x1e1e1e or 0xffffff)
  local fg = color_of("Normal", "fg") or (dark and 0xd4d4d4 or 0x1e1e1e)

  return {
    dark = dark,
    bg = bg,
    fg = fg,
    card = M.mix(bg, fg, 0.05),
    raised = M.mix(bg, fg, 0.12),
    muted = M.mix(fg, bg, 0.4),
    accent = color_of("Function", "fg") or color_of("Special", "fg") or fg,
    -- Unfocused splits sit a shade darker, like background windows on macOS
    inactive = theme_bg and M.mix(bg, 0x000000, dark and 0.15 or 0.04),
  }
end

local function apply()
  local c = derive()
  M.colors = c
  local hl = function(name, spec) vim.api.nvim_set_hl(0, name, spec) end

  -- One material for every popup: same surface, border drawn in the
  -- surface colour, so winborder/pumborder "solid" reads as padding
  hl("NormalFloat", { fg = c.fg, bg = c.card })
  hl("FloatBorder", { fg = c.card, bg = c.card })
  hl("FloatTitle", { fg = c.fg, bg = c.card, bold = true })
  hl("FloatFooter", { fg = c.muted, bg = c.card })

  -- Completion menu: the same card; kind and detail columns stay quiet
  hl("Pmenu", { fg = c.fg, bg = c.card })
  hl("PmenuBorder", { fg = c.card, bg = c.card })
  hl("PmenuSel", { fg = c.fg, bg = c.raised, bold = true })
  hl("PmenuKind", { fg = c.muted, bg = c.card })
  hl("PmenuKindSel", { fg = c.muted, bg = c.raised })
  hl("PmenuExtra", { fg = c.muted, bg = c.card })
  hl("PmenuExtraSel", { fg = c.muted, bg = c.raised })
  hl("PmenuMatch", { fg = c.accent, bg = c.card, bold = true })
  hl("PmenuMatchSel", { fg = c.accent, bg = c.raised, bold = true })
  -- Same match style in every picker (files, grep, palette, explorer search)
  hl("SnacksPickerMatch", { fg = c.accent, bold = true })
  hl("PmenuSbar", { bg = c.card })
  hl("PmenuThumb", { bg = c.raised })

  -- Focus: the current split is the brightest; the line between splits is barely there
  if c.inactive then
    hl("NormalNC", { fg = c.fg, bg = c.inactive })
  end
  hl("WinSeparator", { fg = M.mix(c.bg, c.fg, 0.1), bg = c.inactive })

  -- Shared groups for our own UI (winbar, statusline, palette, shortcut sheet)
  hl("UiMuted", { fg = c.muted })
  hl("UiAccent", { fg = c.accent, bold = true })
  hl("UiKeycap", { fg = c.fg, bg = c.raised, bold = true })

  -- Icons: decorative icons are all one quiet grey (file types, folders,
  -- dashboard, which-key). Colour stays only where it means something:
  -- git status, diagnostics, notification levels. Delete this block to get
  -- per-filetype colours back.
  for _, color in ipairs { "Azure", "Blue", "Cyan", "Green", "Grey", "Orange", "Purple", "Red", "Yellow" } do
    hl("MiniIcons" .. color, { fg = c.muted })
  end
  hl("WhichKeyIcon", { fg = c.muted })
  hl("SnacksDashboardIcon", { fg = c.muted })

  vim.api.nvim_exec_autocmds("User", { pattern = "PaletteChanged", modeline = false })
end

function M.setup()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("core_palette", { clear = true }),
    callback = apply,
  })
  if vim.g.colors_name then
    apply() -- a theme was already loaded before setup
  end
end

return M
