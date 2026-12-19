local wk = require "which-key"

wk.add({
  { "<leader>a", group = "Actions" },
  { "<leader>d", group = "Diagnostics" },
  { "<leader>f", group = "File" },
  { "<leader>g", group = "Git" },
  { "<leader>h", group = "History" },
  { "<leader>i", group = "Inlay Hints" },
  { "<leader>t", group = "Toggle" },
  { "<leader>w", group = "Word" },
  { "<leader>y", group = "Yank/Copy" },

  { "<leader>ds", desc = "Buffer Diagnostics" },

  { "<leader>gb", desc = "Toggle Line Blame" },
  { "<leader>gd", desc = "Diff This" },
  { "<leader>gD", desc = "Diff This (~)" },
  { "<leader>gg", desc = "LazyGit" },
  { "<leader>gh", desc = "Preview Hunk" },
  { "<leader>gH", desc = "Preview Hunk Inline" },
  { "<leader>gr", desc = "Reset Hunk" },
  { "<leader>gs", desc = "Stage Hunk" },
  { "<leader>gv", desc = "Select Hunk" },

  { "<leader>hh", desc = "Command History" },
  { "<leader>hn", desc = "Notification History" },
  { "<leader>hy", desc = "Copy Last Notification" },

  { "<leader>fk", desc = "Show Keymaps" },
  { "<leader>ih", desc = "Toggle Inlay Hints" },
  { "<leader>tf", desc = "Toggle Format on Save" },
  { "<leader>tw", desc = "Toggle Word References" },
  { "<leader>ws", desc = "Check Word Status" },

  { "<leader>yf", desc = "Copy File Name" },
  { "<leader>yp", desc = "Copy Absolute Path" },
  { "<leader>yr", desc = "Copy Relative Path" },

  { ";", group = "Utils" },
  { ";jr", desc = "Run JavaScript file" },
  { ";tc", desc = "Compile TypeScript file" },
  { ";l", desc = "Lazy Plugin Manager" },
  { ";lu", desc = "Lazy Update" },
  { ";m", desc = "Mason LSP Manager" },
  { ";mu", desc = "Mason Update" },
})
