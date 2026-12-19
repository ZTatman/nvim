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
