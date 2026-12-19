-- Entry point: only sets load order. See README.md for the layout.
-- `require "core.options"` loads lua/core/options.lua (:h lua-module-load)

vim.g.mapleader = " " -- must be set before any <leader> keymap
vim.g.maplocalleader = " "

vim.loader.enable() -- cache compiled Lua for faster startup

require "core.options"
require "core.autocmds"
require "core.ui"
require "plugins" -- installs + sets up plugins (vim.pack)
require("core.winbar").setup() -- breadcrumbs; needs mini.icons from plugins
require("core.statusline").setup()
require("core.command_palette").setup() -- <leader><leader>; needs snacks
require("core.shortcuts").setup() -- <leader>?; needs snacks
require "lsp" -- needs mason and nvim-lspconfig from above
require "core.keymaps" -- last, so these win
