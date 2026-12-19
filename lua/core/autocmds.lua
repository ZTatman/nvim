-- Autocommands: callbacks that run on editor events. :h lua-guide-autocommands

local group = vim.api.nvim_create_augroup("user_autocmds", { clear = true })
local autocmd = vim.api.nvim_create_autocmd

-- Highlight yanked text
autocmd("TextYankPost", {
  group = group,
  callback = function()
    vim.hl.on_yank { higroup = "Search", timeout = 200 } -- the accent tint, like search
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
    -- Not in commit/rebase messages: same file name every time, new text.
    -- 'filetype' isn't set yet here (detection runs after us), so ask directly.
    local ft = vim.filetype.match { buf = args.buf } or ""
    if ft:match "commit" or ft:match "rebase" then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(args.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Macro recording shows as a pill in the statusline (core/statusline.lua),
-- so cmdheight stays 0 and the screen doesn't jump a line while recording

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

-- The explorer sidebar sits beside the editor: while it (the tree or its
-- search box) has focus, nothing dims. On WinEnter the other windows get a
-- highlight namespace that draws NormalNC and WinBarNC as focused (per
-- window: the global one doesn't reach the winbar), or the default one back.
-- plugins/snacks.lua marks the explorer's windows with w:explorer.
-- (concrete colours: links inside a namespace don't reach the global groups)
local no_dim = vim.api.nvim_create_namespace "explorer_no_dim"
local function fill_no_dim()
  vim.api.nvim_set_hl(no_dim, "NormalNC", vim.api.nvim_get_hl(0, { name = "Normal", link = false }))
  vim.api.nvim_set_hl(no_dim, "WinBarNC", vim.api.nvim_get_hl(0, { name = "WinBarPath", link = false }))
end
fill_no_dim()
autocmd("User", { group = group, pattern = "PaletteChanged", callback = fill_no_dim })

autocmd("WinEnter", {
  group = group,
  callback = function()
    local ns = vim.w.explorer and no_dim or 0
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.api.nvim_win_get_config(win).relative == "" and not vim.w[win].explorer
        and vim.api.nvim_get_hl_ns { winid = win } ~= ns then
        vim.api.nvim_win_set_hl_ns(win, ns)
      end
    end
  end,
})
