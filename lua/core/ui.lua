-- Built-in UI: ui2 message area and diagnostics. :h ui2  :h vim.diagnostic.config()

-- ui2 is experimental; pcall (like try/catch) keeps startup safe if it changes
pcall(function()
  require("vim._core.ui2").enable {}
end)

vim.diagnostic.config {
  severity_sort = true,
  underline = true,
  update_in_insert = false,
  virtual_text = { spacing = 2, prefix = "●" },
  float = { source = "if_many" },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "󰅚",
      [vim.diagnostic.severity.WARN] = "󰀪",
      [vim.diagnostic.severity.INFO] = "󰋽",
      [vim.diagnostic.severity.HINT] = "󰌶",
    },
  },
  -- Open a float after ]d / [d jumps
  jump = {
    on_jump = function(diagnostic, bufnr)
      if diagnostic then
        vim.diagnostic.open_float { bufnr = bufnr, scope = "cursor", focus = false }
      end
    end,
  },
}
