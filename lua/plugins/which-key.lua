-- which-key: shows next keys after a prefix. Labels come from each keymap's desc.

local wk = require "which-key"

wk.setup {
  preset = "helix", -- compact box in the bottom-right corner
  delay = 300,
  -- Same card as every other popup: solid border reads as padding (core/palette.lua)
  win = { border = "solid", padding = { 0, 1 } },
  -- No icons: rules only cover some keys, so rows looked uneven. Groups keep "+".
  -- A plain gap instead of an arrow between key and name, like the palette.
  icons = { mappings = false, separator = " " },
}

-- Group names for prefixes (shared with the command palette)
wk.add(vim.deepcopy(require "core.keygroups")) -- copy: which-key may modify specs

vim.keymap.set("n", "<leader>?", function()
  wk.show { global = false }
end, { desc = "Buffer keymaps" })
