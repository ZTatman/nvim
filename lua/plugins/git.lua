-- gitsigns: change markers, blame, hunk actions. :h gitsigns
-- Changes tint the line number (numhl) instead of using a sign column.

local bar = { text = "┃" }
local signs = {
  add = bar,
  change = bar,
  delete = { text = "_" },
  topdelete = { text = "‾" },
  changedelete = { text = "~" },
  untracked = { text = "┆" },
}

require("gitsigns").setup {
  signs = signs,
  signs_staged = signs,
  signcolumn = false,
  numhl = true,
  current_line_blame = true,
  current_line_blame_opts = {
    delay = 1000,
    ignore_whitespace = true,
    -- Blame and the diagnostic message share the end of the cursor line, lowest
    -- priority first. Above the diagnostic's (4096) so the error stays by the code.
    virt_text_priority = 5000,
  },
  -- Leading gap so blame doesn't read as part of a diagnostic message before it
  current_line_blame_formatter = "  <author>, <author_time:%R> - <summary>",
  max_file_length = 40000,

  -- Runs per git-tracked buffer; keymaps are buffer-local
  on_attach = function(bufnr)
    local gs = require "gitsigns"
    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
    end

    map("n", "]h", function() gs.nav_hunk "next" end, "Next hunk")
    map("n", "[h", function() gs.nav_hunk "prev" end, "Previous hunk")
    map("n", "<leader>gh", gs.preview_hunk, "Preview hunk")
    map("n", "<leader>gH", gs.preview_hunk_inline, "Preview hunk inline")
    map("n", "<leader>gs", gs.stage_hunk, "Stage / unstage hunk")
    map("n", "<leader>gr", gs.reset_hunk, "Reset hunk")
    map("n", "<leader>gS", gs.stage_buffer, "Stage file")
    map("n", "<leader>gb", gs.toggle_current_line_blame, "Toggle line blame")
    map("n", "<leader>gB", function() gs.blame_line { full = true } end, "Blame popup")
    map("n", "<leader>gd", gs.diffthis, "Diff vs index")
    map("n", "<leader>gv", gs.select_hunk, "Select hunk")
    map({ "o", "x" }, "ih", gs.select_hunk, "Inside hunk") -- dih, yih, ...
  end,
}
