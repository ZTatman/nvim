-- Autocommands: callbacks that run on editor events. :h lua-guide-autocommands

local group = vim.api.nvim_create_augroup("user_autocmds", { clear = true })
local autocmd = vim.api.nvim_create_autocmd

-- Highlight yanked text
autocmd("TextYankPost", {
  group = group,
  callback = function()
    vim.hl.on_yank { higroup = "Visual", timeout = 200 }
  end,
})

-- Auto-save HTML on leaving insert mode (for live-preview)
autocmd("InsertLeave", {
  group = group,
  pattern = "*.html",
  callback = function(args)
    local bo = vim.bo[args.buf]
    if bo.buftype ~= "" or not bo.modifiable or bo.readonly or not bo.modified then
      return
    end
    vim.cmd "silent! write"
  end,
})

-- Reopen files at the last cursor position
autocmd("BufReadPost", {
  group = group,
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(args.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- With cmdheight=0 the "recording @q" hint is hidden; show the cmdline while recording
autocmd("RecordingEnter", { group = group, command = "set cmdheight=1" })
autocmd("RecordingLeave", { group = group, command = "set cmdheight=0" })

-- Terminals: no line numbers, start in insert mode
autocmd("TermOpen", {
  group = group,
  callback = function()
    vim.wo.number = false
    vim.wo.signcolumn = "no"
    vim.cmd "startinsert"
  end,
})

-- No completion menu in picker/prompt inputs: the list itself filters as you type
autocmd("FileType", {
  group = group,
  pattern = { "snacks_picker_input", "snacks_input" },
  callback = function(args)
    vim.bo[args.buf].autocomplete = false
  end,
})
