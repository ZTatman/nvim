-- treesj: split/join arrays, objects, args, JSX props. :h treesj
-- Multicursor is built in now (Q, zq, CTRL-L). :h multicursor

require("treesj").setup {
  use_default_keymaps = false,
  max_join_length = 150,
}

local tsj = require "treesj"
vim.keymap.set("n", "<leader>m", tsj.toggle, { desc = "Split/join toggle" })
vim.keymap.set("n", "<leader>j", tsj.join, { desc = "Join block" })
vim.keymap.set("n", "<leader>s", tsj.split, { desc = "Split block" })
