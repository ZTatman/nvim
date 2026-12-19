-- which-key: shows next keys after a prefix. Labels come from each keymap's desc.

local wk = require "which-key"

wk.setup {
  preset = "helix", -- compact box in the bottom-right corner
  delay = 300,
}

-- Group names for prefixes
wk.add {
  { "<leader>c", group = "Code" },
  { "<leader>d", group = "Diagnostics" },
  { "<leader>f", group = "Find" },
  { "<leader>g", group = "Git" },
  { "<leader>h", group = "History" },
  { "<leader>t", group = "Toggle" },
  { "<leader>v", group = "Live preview" },
  { "<leader>y", group = "Yank path" },
  { ";", group = "Utils" },
  { "gr", group = "LSP (built in)" },
}

vim.keymap.set("n", "<leader>?", function()
  wk.show { global = false }
end, { desc = "Buffer keymaps" })
