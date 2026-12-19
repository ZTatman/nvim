return {
  -- Gitsigns
  {
    "lewis6991/gitsigns.nvim",
    event = "BufReadPre",
    opts = {
      signs = {
        add = { text = "┃" },
        change = { text = "┃" },
        delete = { text = "_" },
        topdelete = { text = "‾" },
        changedelete = { text = "~" },
        untracked = { text = "┆" },
      },
      signs_staged = {
        add = { text = "┃" },
        change = { text = "┃" },
        delete = { text = "_" },
        topdelete = { text = "‾" },
        changedelete = { text = "~" },
        untracked = { text = "┆" },
      },
      signs_staged_enable = true,
      signcolumn = true, -- Toggle with `:Gitsigns toggle_signs`
      numhl = false,     -- Toggle with `:Gitsigns toggle_numhl`
      linehl = false,    -- Toggle with `:Gitsigns toggle_linehl`
      word_diff = false, -- Toggle with `:Gitsigns toggle_word_diff`
      watch_gitdir = {
        follow_files = true,
      },
      auto_attach = true,
      attach_to_untracked = false,
      current_line_blame = true, -- Toggle with `:Gitsigns toggle_current_line_blame`
      current_line_blame_opts = {
        virt_text = true,
        virt_text_pos = "eol", -- "eol" | "overlay" | "right_align"
        delay = 1000,
        ignore_whitespace = true,
        virt_text_priority = 100,
        use_focus = true,
      },
      current_line_blame_formatter = "<author>, <author_time:%R> - <summary>",
      sign_priority = 6,
      update_debounce = 100,
      status_formatter = nil,  -- Use default
      max_file_length = 40000, -- Disable if file is longer than this (in lines)
      preview_config = {
        border = "single",
        style = "minimal",
        relative = "cursor",
        row = 0,
        col = 1,
      },
      on_attach = function(buffer)
        local function map(mode, l, r, desc)
          vim.keymap.set(mode, l, r, { buffer = buffer, desc = desc })
        end

        -- Gitsigns hunks
        map("n", "[h", ":Gitsigns prev_hunk<cr><cr>", "Git: Previous Hunk")
        map("n", "]h", ":Gitsigns next_hunk<cr><cr>", "Git: Next Hunk")
        map("n", "<leader>gh", ":Gitsigns preview_hunk<cr>", "Git: Preview Hunk")
        map("n", "<leader>gH", ":Gitsigns preview_hunk_inline<cr>", "Git: Preview Hunk Inline")
        map("n", "<leader>gv", ":Gitsigns select_hunk<cr>", "Git: Select Hunk")
        map("n", "<leader>gs", ":Gitsigns stage_hunk<cr>", "Git: Stage Hunk")
        map("n", "<leader>gr", ":Gitsigns reset_hunk<cr>", "Git: Reset Hunk")

        -- Additional useful keymaps
        map("n", "<leader>gb", ":Gitsigns toggle_current_line_blame<cr>", "Git: Toggle Line Blame")
        map("n", "<leader>gd", ":Gitsigns diffthis<cr>", "Git: Diff This")
        map("n", "<leader>gD", ":Gitsigns diffthis ~<cr>", "Git: Diff This ~")
      end,
    },
  },
}
