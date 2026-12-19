-- Design tokens derived from whatever colorscheme is active. :h nvim_get_hl()
-- Every UI piece (floats, menus, splits, winbar, statusline) reads
-- these, so any theme keeps the same calm structure. Re-runs on :colorscheme.
--
--   bg      surface 0  the editor background
--   base               bars (winbar, statusline, tabline): bg, or nil on a
--                      transparent theme so the terminal shows through
--   card    surface 1  floats, completion menu, picker, notifications
--   raised  surface 2  selection inside a card, keycaps
--   muted              secondary text: paths, hints, counts
--   accent             the one bright colour: current item, matches
--   git                add / change / delete, softened (line numbers, explorer)
--   kind               symbol kinds (completion, breadcrumb, symbols picker)
--
-- Usage: local c = require("core.palette").colors   (c.card, c.muted, ...)
-- Other modules can rebuild on change with:  autocmd User PaletteChanged

local M = {}

---@class Palette
---@field bg integer
---@field base integer? bg for bars (winbar, statusline, tabline); nil when the theme is transparent
---@field fg integer
---@field card integer
---@field raised integer
---@field muted integer
---@field accent integer
---@field inactive integer? background of unfocused windows (nil if the theme is transparent)
---@field dark boolean
---@field git {add:integer, change:integer, delete:integer}
---@field kind table<string, integer> fn, var, field, type, const, plain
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

--- First of these groups that has a foreground colour
---@param names string[]
---@param fallback integer
local function hue(names, fallback)
  for _, name in ipairs(names) do
    local v = color_of(name, "fg")
    if v then return v end
  end
  return fallback
end

--- Read the theme and compute the tokens.
---@return Palette
local function derive()
  local dark = vim.o.background == "dark"
  local theme_bg = color_of("Normal", "bg") -- nil when the theme is transparent
  local bg = theme_bg or (dark and 0x1e1e1e or 0xffffff)
  local fg = color_of("Normal", "fg") or (dark and 0xd4d4d4 or 0x1e1e1e)

  local muted = M.mix(fg, bg, 0.4)
  -- Meaningful colours come from the theme, pulled a quarter of the way to
  -- grey so they sit with the calm UI instead of shouting over it
  local function soft(names, fallback) return M.mix(hue(names, fallback), muted, 0.25) end

  return {
    dark = dark,
    git = {
      add = soft({ "Added", "GitSignsAdd", "DiagnosticOk" }, 0x81b88b),
      change = soft({ "Changed", "GitSignsChange", "DiagnosticInfo" }, 0x6fa0d8),
      delete = soft({ "Removed", "GitSignsDelete", "DiagnosticError" }, 0xd16969),
    },
    kind = {
      fn = soft({ "@keyword.conditional", "Conditional", "Statement" }, fg),
      -- A theme with no colour for a family shows it as plain text: so do we
      var = soft({ "Identifier", "@variable" }, fg),
      field = soft({ "@property", "@variable.member", "Identifier" }, fg),
      type = soft({ "@type", "Type" }, fg),
      const = soft({ "@constant", "Constant" }, fg),
      plain = muted,
    },
    bg = bg,
    -- Paint bars (winbar, tabline, separators) with this, not bg: nil when
    -- the theme is transparent, so the terminal shows through as it does
    -- behind the text
    base = theme_bg,
    fg = fg,
    card = M.mix(bg, fg, 0.05),
    raised = M.mix(bg, fg, 0.12),
    muted = muted,
    accent = color_of("Function", "fg") or color_of("Special", "fg") or fg,
    -- Unfocused splits sit a shade darker, like background windows on macOS.
    -- Light themes only slightly: the card is darker there too, and floats
    -- over an unfocused split must still stand out from it
    inactive = theme_bg and M.mix(bg, 0x000000, dark and 0.15 or 0.02),
  }
end

local function apply()
  local c = derive()
  M.colors = c
  local hl = function(name, spec)
    vim.api.nvim_set_hl(0, name, spec)
  end

  -- One material for every popup: same surface, border drawn in the
  -- surface colour, so winborder/pumborder "solid" reads as padding
  hl("NormalFloat", { fg = c.fg, bg = c.card })
  hl("FloatBorder", { fg = c.card, bg = c.card })
  -- One title style on every card: quiet grey, normal weight
  hl("FloatTitle", { fg = c.muted, bg = c.card })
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

  -- Pickers are cards too (themes often link them to Normal). The only
  -- line inside is a hairline under the search box, never the text colour.
  hl("SnacksPicker", { fg = c.fg, bg = c.card })
  hl("SnacksPickerBorder", { fg = c.card, bg = c.card })
  hl("SnacksPickerInputBorder", { fg = c.raised, bg = c.card })
  for _, part in ipairs { "", "Input", "Preview", "List" } do
    hl("SnacksPicker" .. part .. "Title", { link = "FloatTitle" })
  end
  -- File name first, folder after it in grey; line numbers in grey on the right
  hl("SnacksPickerDir", { fg = c.muted })
  hl("SnacksPickerRow", { fg = c.muted })
  hl("SnacksPickerCol", { fg = c.muted })
  -- Explorer tree: guides are faint lines on the card (fainter than LineNr)
  hl("SnacksPickerTree", { fg = M.mix(c.card, c.fg, 0.15) })
  hl("SnacksPickerDirectory", { fg = c.fg })
  hl("SnacksPickerPathHidden", { fg = c.muted })
  hl("SnacksPickerPathIgnored", { fg = M.mix(c.muted, c.card, 0.4) })

  -- which-key: the same borderless card. Keys keep the accent; names read
  -- as plain text; groups and separators step back to grey.
  hl("WhichKeyNormal", { fg = c.fg, bg = c.card })
  hl("WhichKeyBorder", { fg = c.card, bg = c.card })
  hl("WhichKeyTitle", { link = "FloatTitle" })
  hl("WhichKey", { fg = c.accent })
  hl("WhichKeyDesc", { fg = c.fg })
  hl("WhichKeyGroup", { fg = c.muted })
  hl("WhichKeySeparator", { fg = c.muted })
  hl("WhichKeyValue", { fg = c.muted })

  -- Search: matches in the buffer use the same accent as matches everywhere
  -- else. A faint tint for all of them, the solid accent for the current one.
  hl("Search", { bg = M.mix(c.bg, c.accent, 0.22) })
  hl("CurSearch", { fg = c.bg, bg = c.accent, bold = true })
  hl("IncSearch", { link = "CurSearch" })
  hl("PmenuSbar", { bg = c.card })
  hl("PmenuThumb", { bg = c.raised })

  -- Focus: the current split is the brightest; the line between splits is barely there
  if c.inactive then
    hl("NormalNC", { fg = c.fg, bg = c.inactive })
  end
  hl("WinSeparator", { fg = M.mix(c.bg, c.fg, 0.1), bg = c.inactive })
  -- Explorer sidebar: the card, and one faint line between it and the
  -- editor (never a band of a third colour)
  hl("SnacksWinSeparator", { fg = M.mix(c.bg, c.fg, 0.14), bg = c.base })
  -- Explorer cursor (plugins/snacks.lua): coloured text, never a row band
  hl("SnacksExplorerCursor", { fg = c.accent, bold = true })

  -- Shared groups for our own UI (winbar, statusline, palette, shortcut sheet)
  hl("UiMuted", { fg = c.muted })
  hl("UiAccent", { fg = c.accent, bold = true })
  hl("UiKeycap", { fg = c.fg, bg = c.raised, bold = true })
  hl("UiCodeBlock", { bg = c.raised }) -- code inside hover cards

  -- File-type icons keep their hue, pulled halfway to grey: a Lua file still
  -- reads blue at a glance, but icons never outshine the names beside them.
  -- The hues are the colours' own names (mini.icons borrows theme groups,
  -- which turned "Azure" yellow under vscode, too close to the accent).
  local icon_hues = {
    Azure = 0x51a0cf, Blue = 0x519aba, Cyan = 0x4ec9b0, Green = 0x8dc149,
    Orange = 0xe37933, Purple = 0xa074c4, Red = 0xcc3e44, Yellow = 0xcbcb41,
  }
  for color, value in pairs(icon_hues) do
    -- (the hues are tuned for dark themes: on a light one, darken them instead)
    hl("MiniIcons" .. color, { fg = M.mix(value, c.dark and c.muted or c.fg, c.dark and 0.5 or 0.45) })
  end
  hl("MiniIconsGrey", { fg = c.muted })

  -- Git: one set of colours for line numbers, explorer and pickers.
  -- Letters (M, A, D) mark git; dots are kept for diagnostics.
  local untracked = M.mix(c.git.add, c.muted, 0.5)
  for _, kind in ipairs { "", "Nr", "Ln" } do
    hl("GitSignsAdd" .. kind, { fg = c.git.add })
    hl("GitSignsChange" .. kind, { fg = c.git.change })
    hl("GitSignsDelete" .. kind, { fg = c.git.delete })
    hl("GitSignsTopdelete" .. kind, { fg = c.git.delete })
    hl("GitSignsChangedelete" .. kind, { fg = c.git.change })
    hl("GitSignsUntracked" .. kind, { fg = untracked })
  end
  for status, fg in pairs {
    [""] = c.git.change, Added = c.git.add, Modified = c.git.change, Deleted = c.git.delete,
    Renamed = c.git.change, Copied = c.git.add, Staged = c.git.add, Unmerged = c.git.delete,
    Untracked = untracked, Ignored = M.mix(c.muted, c.bg, 0.3),
  } do
    hl("SnacksPickerGitStatus" .. status, { fg = fg })
  end

  -- Symbol kinds: one colour per family, the same in completion, the
  -- breadcrumb and the symbols picker (KindFunction, KindField, ...)
  local families = {
    fn = { "Function", "Method", "Constructor" },
    var = { "Variable", "Value", "Reference" },
    field = { "Field", "Property", "Event" },
    type = { "Class", "Struct", "Interface", "Enum", "Module", "Namespace", "Package", "TypeParameter", "Object" },
    const = { "Constant", "EnumMember", "Number", "String", "Boolean", "Array", "Null", "Key", "Color" },
    plain = { "Text", "Keyword", "Snippet", "Operator", "Unit", "File", "Folder" },
  }
  for family, kinds in pairs(families) do
    for _, kind in ipairs(kinds) do
      hl("Kind" .. kind, { fg = c.kind[family] })
      hl("SnacksPickerIcon" .. kind, { link = "Kind" .. kind })
    end
  end

  -- Indent guides: the block you're in gets a faint accent line, the rest
  -- almost disappear
  hl("SnacksIndent", { fg = M.mix(c.bg, c.fg, 0.07) })
  hl("SnacksIndentScope", { fg = M.mix(c.bg, c.accent, 0.35) })
  hl("SnacksIndentChunk", { link = "SnacksIndentScope" })

  -- Matching bracket and other uses of the word under the cursor: a raised
  -- grey background, never a colour or underline (yellow means search)
  hl("MatchParen", { bg = c.raised, bold = true })
  for _, kind in ipairs { "Text", "Read", "Write" } do
    hl("LspReference" .. kind, { bg = M.mix(c.bg, c.fg, 0.08) })
  end

  -- Selection: a cool grey-blue of its own, so it never looks like a match
  hl("Visual", { bg = M.mix(c.bg, hue({ "DiagnosticInfo", "Function" }, 0x6fa0d8), 0.2) })

  hl("WhichKeyIcon", { fg = c.muted })
  hl("SnacksDashboardIcon", { fg = c.muted })
  -- Dashboard reads like which-key: plain names, accent keys, a calm wordmark
  hl("SnacksDashboardHeader", { fg = c.fg, bold = true })
  hl("SnacksDashboardDesc", { fg = c.fg })
  hl("SnacksDashboardKey", { fg = c.accent })
  hl("SnacksDashboardTitle", { fg = c.muted })
  hl("SnacksDashboardFooter", { fg = c.muted })
  hl("SnacksDashboardDir", { fg = c.muted })
  hl("SnacksDashboardFile", { fg = c.fg })

  -- Text-only groups: many themes paint them with the editor bg (or reverse),
  -- which shows as a block on cards and in unfocused splits. Keep the colour,
  -- drop the background.
  for _, name in ipairs {
    -- Link targets first, so groups linked to them keep the link
    "NonText", "EndOfBuffer", "Whitespace", "SpecialKey", "Conceal", "Directory",
    "Title", "LspInlayHint", "LspCodeLens", "GitSignsCurrentLineBlame", "SignColumn", "FoldColumn",
  } do
    local spec = vim.api.nvim_get_hl(0, { name = name, link = false })
    if spec.bg or spec.reverse then
      spec.bg, spec.reverse, spec.ctermbg = nil, nil, nil
      if spec.cterm then spec.cterm.reverse = nil end
      hl(name, spec)
    end
  end

  -- Line numbers: no background (so unfocused splits stay one surface) and
  -- the same two greys in every theme
  hl("LineNr", { fg = M.mix(c.bg, c.fg, 0.33) })
  hl("LineNrAbove", { link = "LineNr" })
  hl("LineNrBelow", { link = "LineNr" })
  hl("CursorLineNr", { fg = M.mix(c.bg, c.fg, 0.85) })

  -- Current row in lists: the raised surface in every theme
  hl("SnacksPickerListCursorLine", { link = "PmenuSel" })
  hl("SnacksPickerPreviewCursorLine", { bg = c.raised })
  hl("CursorLine", { bg = M.mix(c.bg, c.fg, 0.09) })
  hl("CursorColumn", { link = "CursorLine" })
  hl("Folded", { fg = c.muted, bg = c.card })
  hl("QuickFixLine", { bg = c.raised, bold = true })

  -- Messages (ui2 shows them on the card): colour only, never a block
  -- The theme's own message colour; a theme that draws the message as a
  -- block (reverse, or light text on a coloured bg) gives the block's colour
  local function msg_fg(name, fallback)
    local s = vim.api.nvim_get_hl(0, { name = name, link = false })
    if s.reverse then return s.fg or fallback end
    if s.bg and s.bg ~= c.bg then return s.bg end
    return s.fg or fallback
  end
  hl("ErrorMsg", { fg = msg_fg("ErrorMsg", c.git.delete) })
  hl("WarningMsg", { fg = msg_fg("WarningMsg", c.accent) })
  hl("ModeMsg", { fg = c.muted })
  hl("MoreMsg", { fg = c.accent })
  hl("Question", { fg = c.accent })

  -- Diffs in the git colours; tabs (only with 2+ tabs) on the editor surface
  hl("DiffAdd", { bg = M.mix(c.bg, c.git.add, 0.15) })
  hl("DiffChange", { bg = M.mix(c.bg, c.git.change, 0.10) })
  hl("DiffText", { bg = M.mix(c.bg, c.git.change, 0.25) })
  hl("DiffDelete", { fg = M.mix(c.bg, c.git.delete, 0.5), bg = M.mix(c.bg, c.git.delete, 0.12) })
  hl("TabLineFill", { bg = c.base })
  hl("TabLine", { fg = c.muted, bg = c.base })
  hl("TabLineSel", { fg = c.fg, bg = c.base, bold = true })

  vim.api.nvim_exec_autocmds("User", { pattern = "PaletteChanged", modeline = false })
end

function M.setup()
  local group = vim.api.nvim_create_augroup("core_palette", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = apply })
  -- :set background can reset colours without firing ColorScheme (a theme
  -- that only has a dark style falls back to Neovim's defaults), which would
  -- leave our groups from the old theme. Re-read once the change settles.
  vim.api.nvim_create_autocmd("OptionSet", {
    group = group,
    pattern = "background",
    callback = vim.schedule_wrap(apply),
  })
  if vim.g.colors_name then
    apply() -- a theme was already loaded before setup
  end
end

return M
