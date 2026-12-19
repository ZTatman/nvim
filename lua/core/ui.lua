-- Built-in UI: ui2 message area and diagnostics. :h ui2  :h vim.diagnostic.config()

-- ui2 is experimental; pcall (like try/catch) keeps startup safe if it changes
pcall(function()
  require("vim._core.ui2").enable {}
end)

local S = vim.diagnostic.severity

-- Calm by default: other lines get a squiggle and a tinted line number;
-- the message itself appears only on the line you're on.
vim.diagnostic.config {
  severity_sort = true,
  update_in_insert = false,
  underline = { severity = { min = S.WARN } }, -- hints/info don't squiggle
  -- End of line rather than virtual_lines, so text below never jumps as you move
  virtual_text = { current_line = true, spacing = 2, prefix = "●" },
  float = { source = "if_many" },
  -- signcolumn is off, so the line number takes the severity colour instead.
  -- The icons only show if you turn the sign column back on.
  signs = {
    text = { [S.ERROR] = "󰅚", [S.WARN] = "󰀪", [S.INFO] = "󰋽", [S.HINT] = "󰌶" },
    numhl = {
      [S.ERROR] = "DiagnosticError",
      [S.WARN] = "DiagnosticWarn",
      [S.INFO] = "DiagnosticInfo",
      [S.HINT] = "DiagnosticHint",
    },
  },
  -- After ]d / [d the message is already at the end of the line. Open a
  -- float only when it can't be read there: too long, several lines, or
  -- more than one diagnostic under the cursor.
  jump = {
    on_jump = function(diagnostic, bufnr)
      if not diagnostic then
        return
      end
      local info = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1]
      local line = vim.api.nvim_buf_get_lines(bufnr, diagnostic.lnum, diagnostic.lnum + 1, false)[1] or ""
      local room = info.width - info.textoff - vim.fn.strdisplaywidth(line) - 4 -- spacing + "● "
      local here = vim.diagnostic.get(bufnr, { lnum = diagnostic.lnum })
      local fits = #here == 1 and not diagnostic.message:find "\n"
        and vim.fn.strdisplaywidth(diagnostic.message) <= room
      if not fits then
        vim.diagnostic.open_float { bufnr = bufnr, scope = "cursor", focus = false, header = "" }
      end
    end,
  },
}

-- Hover cards (K) and other LSP popups: the symbol's name as a quiet title,
-- and code blocks on the raised surface across the full width, so code reads
-- apart from the prose around it. Wraps Neovim's own popup function.
local open_preview = vim.lsp.util.open_floating_preview
local code_ns = vim.api.nvim_create_namespace "core_hover_code"
---@diagnostic disable-next-line: duplicate-set-field
vim.lsp.util.open_floating_preview = function(contents, syntax, opts)
  opts = opts or {}
  if opts.focus_id == "textDocument/hover" and not opts.title then
    local word = vim.fn.expand "<cword>"
    if word ~= "" then
      opts.title = " " .. word .. " "
    end
  end
  local buf, win = open_preview(contents, syntax, opts)
  if syntax == "markdown" and vim.api.nvim_buf_is_valid(buf) then
    vim.api.nvim_buf_clear_namespace(buf, code_ns, 0, -1) -- K again reuses the window
    local in_code = false
    for i, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
      local fence = line:match "^%s*```"
      if fence or in_code then
        vim.api.nvim_buf_set_extmark(buf, code_ns, i - 1, 0, { line_hl_group = "UiCodeBlock", priority = 50 })
      end
      if fence then
        in_code = not in_code
      end
    end
  end
  return buf, win
end
