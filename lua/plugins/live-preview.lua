-- live-preview: serves HTML/Markdown at localhost:5500 with reload. :h livepreview

local util = require "core.util"

require("livepreview.config").set {
  port = 5500,
  browser = "default",
  dynamic_root = false,
  sync_scroll = true,
  -- no `picker`: falls back to vim.ui.select, which snacks handles
}

local map = vim.keymap.set
map("n", "<leader>vp", function()
  vim.cmd "LivePreview start"
  util.notify("Serving at http://localhost:5500", nil, "Live Preview")
end, { desc = "Start live preview" })
map("n", "<leader>vP", "<cmd>LivePreview close<cr>", { desc = "Stop live preview" })
map("n", "<leader>vf", "<cmd>LivePreview pick<cr>", { desc = "Pick file to preview" })
