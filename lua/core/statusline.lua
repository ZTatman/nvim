-- Quiet statusline: you only read it when you need to.
--
--   Normal:                                       3/12   main  ● 2  ● 1   41:3
--   Insert:  INSERT                                       main  ● 2  ● 1   41:9
--
-- Same background as the editor, everything grey. The mode shows only when
-- you leave Normal mode, as a small tinted pill. A spinner appears while a
-- language server is busy; the search match count while a search is lit
-- (cmdheight=0 hides Neovim's own). :h 'statusline'

local M = {}

local MODES = {
  i = { "INSERT", "Insert" },
  v = { "VISUAL", "Visual" },
  V = { "V-LINE", "Visual" },
  ["\22"] = { "V-BLOCK", "Visual" }, -- <C-v>
  s = { "SELECT", "Visual" },
  S = { "S-LINE", "Visual" },
  ["\19"] = { "S-BLOCK", "Visual" }, -- <C-s>
  R = { "REPLACE", "Replace" },
  c = { "COMMAND", "Command" },
  t = { "TERMINAL", "Terminal" },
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

-- LSP progress: work in flight per client, and a spinner frame -----------

---@type table<string, {client: integer, at: integer}>
local busy = {}
local frame = 1
local timer ---@type uv.uv_timer_t?

local function any_busy()
  local now = vim.uv.now()
  for key, work in pairs(busy) do
    if now - work.at > 60000 then
      busy[key] = nil
    end -- server never sent "end"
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

local function mode()
  local m = MODES[vim.api.nvim_get_mode().mode:sub(1, 1)]
  if not m then
    return ""
  end -- Normal (and operator-pending): nothing
  return hl("StlMode" .. m[2], " " .. m[1] .. " ") .. hl("StatusLine", "  ")
end

local function search()
  if vim.v.hlsearch == 0 then
    return ""
  end
  local ok, s = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 20 })
  if not ok or not s.total or s.total == 0 then
    return ""
  end
  local total = s.incomplete == 2 and ">" .. s.maxcount or tostring(s.total)
  return s.current .. "/" .. total
end

local function diagnostics()
  local counts = vim.diagnostic.count(0)
  local S = vim.diagnostic.severity
  local out = {}
  if (counts[S.ERROR] or 0) > 0 then
    table.insert(out, hl("StlError", "● " .. counts[S.ERROR]))
  end
  if (counts[S.WARN] or 0) > 0 then
    table.insert(out, hl("StlWarn", "● " .. counts[S.WARN]))
  end
  return table.concat(out, hl("StatusLine", "  "))
end

local function branch()
  local head = vim.b.gitsigns_head or vim.g.gitsigns_head
  return (head and head ~= "") and (" " .. head) or ""
end

function M.render()
  local right = {}
  for _, piece in ipairs {
    hl("StatusLine", search()),
    hl("StatusLine", lsp_status()),
    hl("StatusLine", branch()),
    diagnostics(),
    "%#StatusLine#%l:%v", -- line:screen column; raw items, not escaped text
  } do
    if piece:gsub("%%#%w+#", "") ~= "" then
      table.insert(right, piece)
    end
  end
  return " " .. mode() .. "%=" .. table.concat(right, hl("StatusLine", "   ")) .. " "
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
  vim.api.nvim_set_hl(0, "StatusLine", { fg = c.muted, bg = c.bg })
  vim.api.nvim_set_hl(0, "StatusLineNC", { fg = c.muted, bg = c.bg })
  vim.api.nvim_set_hl(0, "StlError", { fg = fg_of("DiagnosticError", c.fg), bg = c.bg })
  vim.api.nvim_set_hl(0, "StlWarn", { fg = fg_of("DiagnosticWarn", c.fg), bg = c.bg })

  -- Mode pills: the mode's colour as text on a faint tint of itself
  local pills = {
    Insert = fg_of("DiagnosticOk", c.accent),
    Visual = fg_of("Keyword", c.accent),
    Replace = fg_of("DiagnosticError", c.accent),
    Command = fg_of("DiagnosticWarn", c.accent),
    Terminal = fg_of("DiagnosticInfo", c.accent),
  }
  for name, color in pairs(pills) do
    vim.api.nvim_set_hl(0, "StlMode" .. name, { fg = color, bg = P.mix(c.bg, color, 0.2), bold = true })
  end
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
      if type(value) ~= "table" then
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
        if work.client == ev.data.client_d then
          busy[key] = nil
        end
      end
    end,
  })

  vim.api.nvim_create_autocmd({ "ModeChanged", "DiagnosticChanged", "BufEnter" }, { group = group, callback = redraw })
  vim.api.nvim_create_autocmd("User", { group = group, pattern = "GitSignsUpdate", callback = redraw })
  vim.api.nvim_create_autocmd("User", { group = group, pattern = "PaletteChanged", callback = set_highlights })

  set_highlights()
  vim.o.statusline = "%{%v:lua.require'core.statusline'.render()%}"
end

return M
