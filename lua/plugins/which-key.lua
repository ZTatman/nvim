-- which-key: shows next keys after a prefix. Labels come from each keymap's desc.

local wk = require "which-key"

wk.setup {
  preset = "helix", -- compact box in the bottom-right corner
  delay = 300,
  -- No icons: rules only cover some keys, so rows looked uneven. Groups keep "+".
  icons = { mappings = false },
}

-- Group names for prefixes (shared with the command palette)
wk.add(vim.deepcopy(require "core.keygroups")) -- copy: which-key may modify specs

vim.keymap.set("n", "<leader>?", function()
  wk.show { global = false }
end, { desc = "Buffer keymaps" })
