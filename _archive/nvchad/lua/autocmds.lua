local augroup = vim.api.nvim_create_augroup
local autocmd = vim.api.nvim_create_autocmd

local user_autocmds = augroup("user_autocmds", { clear = true })

-- Highlight yanked text
autocmd("TextYankPost", {
  group = user_autocmds,
  pattern = "*",
  callback = function()
    vim.hl.on_yank({ higroup = "Visual", timeout = 200 })
  end,
})

-- Auto-save HTML files on leaving insert mode for live preview
autocmd("InsertLeave", {
  group = user_autocmds,
  pattern = "*.html",
  callback = function(args)
    local bo = vim.bo[args.buf]
    if bo.buftype ~= "" or not bo.modifiable or bo.readonly or not bo.modified then
      return
    end
    vim.cmd("silent! write")
  end,
})
