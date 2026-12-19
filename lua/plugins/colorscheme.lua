-- vscode.nvim. Try other themes with <leader>th.
-- Float, menu and split colours come from lua/core/palette.lua, which
-- derives them from whichever theme is active.

require("core.palette").setup() -- before :colorscheme, so its autocmd catches it

require("vscode").setup {
  style = "dark",
  italic_comments = true,
}

vim.cmd.colorscheme "vscode"
