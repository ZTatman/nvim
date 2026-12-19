-- Spotlight statusline: grey text at rest, a pill only for what's happening.
--
--   Rest:                                            main   ● 2  ● 1   41:3
--   Busy:   insert   ● rec @q           3/12   lua_ls ⠹    main   ● 2   41:9
--
-- Same background as the editor, so the bar itself disappears. Pills mean
-- "now": the mode outside Normal, a macro recording, a lit search (its match
-- count; cmdheight=0 hides Neovim's own), a busy language server. Everything
-- else stays plain grey. Pill ends are Nerd Font half circles. :h 'statusline'

local M = {}

local MODES = {
  i = { "insert", "Insert" },
  v = { "visual", "Visual" },
  V = { "v-line", "Visual" },
  ["\22"] = { "v-block", "Visual" }, -- <C-v>
  s = { "select", "Visual" },
  S = { "s-line", "Visual" },
  ["\19"] = { "s-block", "Visual" }, -- <C-s>
  R = { "replace", "Replace" },
  c = { "command", "Command" },
  t = { "terminal", "Terminal" },
}

local SPINNER = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }

---@param s string
local function esc(s)
  return (s:gsub("%%", "%%%%"))
end

---@param group string
---@param text string
local function hl(group, text)
  return "%#" .. group .. "#" .. esc(text)
end

local CAP_L, CAP_R = "\u{e0b6}", "\u{e0b4}" --  

-- The caps are Powerline glyphs: in iTerm2 turn on "Use built-in Powerline
-- glyphs" (the Neovim profile does) so they're drawn at the full cell height
-- and match the pill's background exactly. One space inside each end.

--- Text on a rounded pill; each kind has a body group and a cap group
---@param kind string
---@param text string
local function pill(kind, text)
  local cap = "StlPill" .. kind .. "Cap"
  return hl(cap, CAP_L) .. hl("StlPill" .. kind, " " .. text .. " ") .. hl(cap, CAP_R)
end

-- LSP progress: work in flight per client, and a spinner frame -----------

---@type table<string, {client: integer, at: integer}>
local busy = {}
local frame = 1
local timer ---@type uv.uv_timer_t?

local function any_busy()
  local now = vim.uv.now()
  for key, work in pairs(busy) do
    -- Server never sent "end", or quit without an LspDetach (no buffers)
    if now - work.at > 60000 or not vim.lsp.get_client_by_id(work.client) then
      busy[key] = nil
    end
  end
  return next(busy) ~= nil
end

local function tick()
  if any_busy() then
    frame = frame % #SPINNER + 1
  elseif timer then
    timer:stop()
  end
  vim.cmd "redrawstatus"
end

local function lsp_status()
  if not any_busy() then
    return ""
  end
  local names = {}
  for _, work in pairs(busy) do
    local client = vim.lsp.get_client_by_id(work.client)
    if client then
      names[client.name] = true
    end
  end
  return table.concat(vim.tbl_keys(names), " ") .. " " .. SPINNER[frame]
end

-- Pieces ------------------------------------------------------------------

-- Typing in a picker or prompt is not editing: no mode pill there
local PROMPTS = { snacks_picker_input = true, snacks_input = true }

local function mode()
  if PROMPTS[vim.bo.filetype] then
    return ""
  end
  local m = MODES[vim.api.nvim_get_mode().mode:sub(1, 1)]
  if not m then
    return ""
  end -- Normal (and operator-pending): nothing
  return pill("Mode" .. m[2], m[1])
end

local function recording()
  local reg = vim.fn.reg_recording()
  return reg ~= "" and pill("Rec", "● rec @" .. reg) or ""
end

local function search()
  if vim.v.hlsearch == 0 then
    return ""
  end
  local ok, s = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 20 })
  if not ok or not s.total or s.total == 0 then
    return ""
  end
  if s.incomplete == 1 then
    return "?/??" -- timed out: the partial numbers would be wrong (Neovim shows the same)
  end
  local total = s.incomplete == 2 and ">" .. s.maxcount or tostring(s.total)
  return s.current .. "/" .. total
end

local function diagnostics()
  local counts = vim.diagnostic.count(0)
  local S = vim.diagnostic.severity
  local out = {}
  -- Coloured dot, grey count: the colour says which, the number stays quiet
  if (counts[S.ERROR] or 0) > 0 then
    table.insert(out, hl("StlError", "●") .. hl("StatusLine", " " .. counts[S.ERROR]))
  end
  if (counts[S.WARN] or 0) > 0 then
    table.insert(out, hl("StlWarn", "●") .. hl("StatusLine", " " .. counts[S.WARN]))
  end
  return table.concat(out, hl("StatusLine", "  "))
end

local function branch()
  local head = vim.b.gitsigns_head or vim.g.gitsigns_head
  return (head and head ~= "") and (" " .. head) or ""
end

--- Non-empty pieces joined by a gap
---@param pieces string[]
---@param gap string
local function join(pieces, gap)
  local out = {}
  for _, piece in ipairs(pieces) do
    if piece ~= "" then
      table.insert(out, piece)
    end
  end
  return table.concat(out, hl("StatusLine", gap))
end

--- Width of the explorer sidebar when it's open on the left edge, else 0
local function sidebar_width()
  if not _G.Snacks then
    return 0
  end
  for _, picker in ipairs(Snacks.picker.get { source = "explorer" }) do -- (this tab's)
    local root = picker.layout and picker.layout.root
    local win = root and root.win
    if win and vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_config(win).relative == "" then
      local pos = vim.api.nvim_win_get_position(win)
      if pos[2] == 0 then
        return vim.api.nvim_win_get_width(win)
      end
    end
  end
  return 0
end

function M.render()
  local count, work = search(), lsp_status()
  local left = join({ mode(), recording() }, " ")
  local right = join({
    count ~= "" and pill("Search", count) or "",
    work ~= "" and pill("Lsp", work) or "",
    branch() ~= "" and hl("StatusLine", branch()) or "",
    diagnostics(),
    "%#StatusLine#%l:%v", -- line:screen column; raw items, not escaped text
  }, "   ")
  -- No bar of its own: under the explorer (on the left) the row is the
  -- explorer's card, under the editor it's the editor; the pills float over
  -- both. If they don't fit over the explorer, the plain row it is.
  local strip, fill = "StatusLine", ""
  local side = sidebar_width()
  local pad = side - 1 - vim.api.nvim_eval_statusline(left, {}).width
  if side > 0 and pad >= 0 then
    strip, fill = "StatusLineCard", (" "):rep(pad)
    left = left:gsub("Cap#", "CapCard#"):gsub("%%#StatusLine#", "%%#StatusLineCard#")
  end
  return hl(strip, " ") .. left .. hl(strip, fill) .. "%#StatusLine#%=" .. right .. hl("StatusLine", " ")
end

-- Highlights from the palette --------------------------------------------

local function set_highlights()
  local P = require "core.palette"
  local c = P.colors
  if not c.bg then
    return
  end
  local fg_of = function(name, fallback)
    return vim.api.nvim_get_hl(0, { name = name, link = false }).fg or fallback
  end
  vim.api.nvim_set_hl(0, "StatusLine", { fg = c.muted, bg = c.base })
  vim.api.nvim_set_hl(0, "StatusLineNC", { fg = c.muted, bg = c.base })
  vim.api.nvim_set_hl(0, "StatusLineCard", { fg = c.muted, bg = c.card })
  vim.api.nvim_set_hl(0, "StatusLineTerm", { link = "StatusLine" })
  vim.api.nvim_set_hl(0, "StatusLineTermNC", { link = "StatusLine" })
  vim.api.nvim_set_hl(0, "StlError", { fg = fg_of("DiagnosticError", c.fg), bg = c.base })
  vim.api.nvim_set_hl(0, "StlWarn", { fg = fg_of("DiagnosticWarn", c.fg), bg = c.base })

  ---@param kind string
  ---@param fg integer
  ---@param bg integer
  local function set_pill(kind, fg, bg)
    vim.api.nvim_set_hl(0, "StlPill" .. kind, { fg = fg, bg = bg })
    vim.api.nvim_set_hl(0, "StlPill" .. kind .. "Cap", { fg = bg, bg = c.base })
    vim.api.nvim_set_hl(0, "StlPill" .. kind .. "CapCard", { fg = bg, bg = c.card })
  end

  -- Mode and recording: the colour as text on a faint tint of itself
  local error = fg_of("DiagnosticError", c.accent)
  local tinted = {
    ModeInsert = fg_of("DiagnosticOk", c.accent),
    ModeVisual = fg_of("Keyword", c.accent),
    ModeReplace = error,
    ModeCommand = fg_of("DiagnosticWarn", c.accent),
    ModeTerminal = fg_of("DiagnosticInfo", c.accent),
    Rec = error,
  }
  for kind, color in pairs(tinted) do
    set_pill(kind, color, P.mix(c.bg, color, 0.2))
  end
  -- Search is what you're looking at: raised, in the match colour.
  -- A busy server is background news: a plain card, grey text.
  set_pill("Search", c.accent, c.raised)
  set_pill("Lsp", c.muted, c.card)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("core_statusline", { clear = true })
  -- Scheduled, not immediate: plugins briefly switch modes (snacks runs
  -- `:normal` in its preview while you type in a picker). Redrawing during
  -- that blip clamps the input cursor back one character, so typed text
  -- lands before the first letter.
  local redraw = vim.schedule_wrap(function()
    vim.cmd "redrawstatus"
  end)

  vim.api.nvim_create_autocmd("LspProgress", {
    group = group,
    callback = function(ev)
      local value = ev.data.params.value
      -- No kind: partial results, not work progress, and they never "end"
      if type(value) ~= "table" or not value.kind then
        return
      end
      local key = ev.data.client_id .. ":" .. tostring(ev.data.params.token)
      if value.kind == "end" then
        busy[key] = nil
      else
        busy[key] = { client = ev.data.client_id, at = vim.uv.now() }
        timer = timer or vim.uv.new_timer()
        if timer and not timer:is_active() then
          timer:start(0, 100, vim.schedule_wrap(tick))
        end
      end
      redraw()
    end,
  })

  vim.api.nvim_create_autocmd("LspDetach", {
    group = group,
    callback = function(ev)
      for key, work in pairs(busy) do
        if work.client == ev.data.client_id then
          busy[key] = nil
        end
      end
    end,
  })

  vim.api.nvim_create_autocmd(
    -- WinResized: the explorer opening, closing or resizing moves the card strip
    { "ModeChanged", "DiagnosticChanged", "BufEnter", "RecordingEnter", "RecordingLeave", "WinResized" },
    { group = group, callback = redraw }
  )
  vim.api.nvim_create_autocmd("User", { group = group, pattern = "GitSignsUpdate", callback = redraw })
  vim.api.nvim_create_autocmd("User", { group = group, pattern = "PaletteChanged", callback = set_highlights })

  set_highlights()
  vim.o.statusline = "%{%v:lua.require'core.statusline'.render()%}"
end

return M
