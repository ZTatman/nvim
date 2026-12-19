-- General keymaps. Plugin keymaps live in their plugin file. :h vim.keymap.set()

local util = require "core.util"
local map = vim.keymap.set

-- Editing
map({ "n", "i" }, "<C-s>", "<cmd>w<cr>", { desc = "Save file" })
map({ "n", "i" }, "<C-z>", "<cmd>undo<cr>", { desc = "Undo" })
map({ "n", "i" }, "<C-S-z>", "<cmd>redo<cr>", { desc = "Redo" })
map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })
map("n", "<leader>/", "gcc", { remap = true, desc = "Toggle comment" }) -- remap: use built-in gc
map("x", "<leader>/", "gc", { remap = true, desc = "Toggle comment" })

-- Windows and buffers
map("n", "<C-h>", "<C-w>h", { desc = "Window left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window down" })
map("n", "<C-k>", "<C-w>k", { desc = "Window up" })
map("n", "<C-l>", "<C-w>l", { desc = "Window right" })
map("n", "<Tab>", "<cmd>bnext<cr>", { desc = "Next buffer" }) -- note: shadows <C-i>
map("n", "<S-Tab>", "<cmd>bprevious<cr>", { desc = "Previous buffer" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Leave terminal mode" })

-- Copy file paths to clipboard. :h expand()
map("n", "<leader>yf", function() vim.fn.setreg("+", vim.fn.expand "%:t") end, { desc = "Copy file name" })
map("n", "<leader>yr", function() vim.fn.setreg("+", vim.fn.expand "%") end, { desc = "Copy relative path" })
map("n", "<leader>yp", function() vim.fn.setreg("+", vim.fn.expand "%:p") end, { desc = "Copy absolute path" })

-- Optional built-in plugins. :h :Undotree  :h :DiffTool
pcall(vim.cmd.packadd, "nvim.undotree")
pcall(vim.cmd.packadd, "nvim.difftool")
map("n", "<leader>u", "<cmd>Undotree<cr>", { desc = "Undo tree" })
map("n", "<leader>gD", ":DiffTool ", { desc = "Diff two files/folders" })

-- ; utilities
map("n", ";jr", function()
  vim.cmd "write"
  util.run_in_split("node " .. vim.fn.shellescape(vim.fn.expand "%:p"))
end, { desc = "Run JS file with node" })

map("n", ";tc", function()
  vim.cmd "write"
  util.run_in_split("tsc " .. vim.fn.shellescape(vim.fn.expand "%:p"))
end, { desc = "Compile TS file with tsc" })

map("n", ";pu", function() vim.pack.update() end, { desc = "Update plugins" })
map("n", ";m", "<cmd>Mason<cr>", { desc = "Mason" })
map("n", ";r", "<cmd>restart<cr>", { desc = "Restart Neovim" })
map("n", ";h", "<cmd>checkhealth<cr>", { desc = "Health check" })
