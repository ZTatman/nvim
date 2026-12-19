return {
  -- Conform
  {
    "stevearc/conform.nvim",
    -- event = "BufWritePre", -- uncomment for format on save
    opts = require "configs.conform",
  },

  -- Lspsaga
  {
    "nvimdev/lspsaga.nvim",
    event = "LspAttach",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-tree/nvim-web-devicons",
    },
    opts = {
      ui = {
        border = "rounded",
        title = true,
      },
      hover = {
        max_width = 0.6,
        max_height = 0.6,
        open_link = "gx",
      },
      diagnostic = {
        keys = {
          quit = { "q", "<ESC>" },
          exec_action = "o",
          toggle_action = "a",
        },
      },
      symbol_in_winbar = {
        enable = true,
        separator = " › ",
        hide_keyword = true,
      },
      code_action = {
        num_shortcut = true,
        show_server_name = true,
        keys = {
          quit = { "q", "<ESC>" },
          exec = "<CR>",
        },
      },
    },
  },
}
