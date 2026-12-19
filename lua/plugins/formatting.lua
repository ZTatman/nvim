-- conform.nvim: format on save with CLI formatters, LSP as fallback. :h conform

local util = require "core.util"

require("conform").setup {
  formatters_by_ft = {
    javascript = { "prettier" },
    typescript = { "prettier" },
    javascriptreact = { "prettier" },
    typescriptreact = { "prettier" },
    css = { "prettier" },
    scss = { "prettier" },
    html = { "prettier" },
    json = { "prettier" },
    yaml = { "prettier" },
    markdown = { "prettier" },
    lua = { "stylua" },
    python = { "black" },
    c = { "clang_format" },
    cpp = { "clang_format" },
  },

  -- Called before each save; returning nil skips formatting
  format_on_save = function()
    if vim.g.disable_autoformat then
      return nil
    end
    return { timeout_ms = 500, lsp_format = "fallback" }
  end,

  formatters = {
    prettier = {
      prepend_args = { "--no-single-quote", "--no-jsx-single-quote", "--print-width", "120" },
    },
  },
}

vim.o.formatexpr = "v:lua.require'conform'.formatexpr()" -- gq uses conform

vim.keymap.set({ "n", "x" }, "<leader>cf", function()
  require("conform").format { lsp_format = "fallback" }
end, { desc = "Format" })

vim.keymap.set("n", "<leader>tf", function()
  util.toggle("Format on save", function()
    return not vim.g.disable_autoformat
  end, function(on)
    vim.g.disable_autoformat = not on
  end)
end, { desc = "Toggle format on save" })
