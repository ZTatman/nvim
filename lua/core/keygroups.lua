-- Names for key prefixes, in display order. Read by which-key (popup labels)
-- and the command palette (section names), so they stay in sync.

---@type {[1]: string, group: string}[]
return {
  { "<leader>f", group = "Find" },
  { "<leader>c", group = "Code" },
  { "<leader>g", group = "Git" },
  { "<leader>d", group = "Diagnostics" },
  { "<leader>t", group = "Toggle" },
  { "<leader>i", group = "Inlay hints" }, -- else which-key shows "+1 keymap"
  { "<leader>h", group = "History" },
  { "<leader>v", group = "Live preview" },
  { "<leader>y", group = "Yank path" },
  { ";", group = "Utils" },
  { "gr", group = "LSP (built in)" },
}
