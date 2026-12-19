-- Themes: vscode.nvim (default) and minimal.nvim (minimal, minimal-base16).
-- Pick one with <leader>th or "Change theme" in the command palette: it
-- previews as you move and is remembered next time you start Neovim.
-- Float, menu and split colours come from lua/core/palette.lua, which
-- derives them from whichever theme is active.

local DEFAULT = "vscode"
local STATE_FILE = vim.fn.stdpath "state" .. "/theme"

require("core.palette").setup() -- before :colorscheme, so its autocmd catches it

require("vscode").setup {
  style = "dark",
  italic_comments = true,
}

-- Remember whatever is chosen, through the picker or :colorscheme. Previews
-- in the picker also land here, but it puts the original back on cancel.
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("remember_theme", { clear = true }),
  callback = function(ev)
    -- minimal.nvim sets its name, then runs :hi clear, which wipes it again
    vim.g.colors_name = vim.g.colors_name or ev.match
    pcall(vim.fn.writefile, { ev.match }, STATE_FILE)
  end,
})

-- Last theme picked, if it's still installed
local ok, saved = pcall(vim.fn.readfile, STATE_FILE)
local name = ok and saved[1] or DEFAULT
if not pcall(vim.cmd.colorscheme, name) then
  vim.cmd.colorscheme(DEFAULT)
end
