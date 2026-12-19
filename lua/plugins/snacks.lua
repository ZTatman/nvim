-- snacks.nvim: picker, explorer, notifier, dashboard, terminal, lazygit, indent.
-- Docs: https://github.com/folke/snacks.nvim/tree/main/docs

local util = require "core.util"

require("snacks").setup {
  bigfile = { enabled = true },
  -- Start screen: greeting, recent files in this project, quick actions.
  -- Built in core/start.lua (the default "startup" section needs lazy.nvim)
  dashboard = {
    enabled = true,
    sections = function() return require("core.start").sections() end,
  },
  explorer = { enabled = true },
  indent = { enabled = true },
  input = { enabled = true },
  notifier = {
    enabled = true,
    timeout = 3000,
    top_down = false,
    -- The card, the level's icon on the left in its colour, plain text
    style = function(buf, notif, ctx)
      ctx.opts.border = "solid"
      -- The card, not the level's colour; a toast is never the current window.
      -- (core/palette.lua keeps LineNr and NonText bg-free, so snacks' " "
      -- statuscolumn and eol padding sit on the card too)
      ctx.opts.wo.winhighlight = "Normal:NormalFloat,NormalNC:NormalFloat"
      ctx.opts.wo.winblend = 0 -- exactly the card colour, like every other card
      local icon = vim.trim(notif.icon) .. " " -- in the text, so the width counts it
      local lines = vim.split(notif.msg, "\n")
      for i, line in ipairs(lines) do
        lines[i] = (i == 1 and icon or (" "):rep(vim.api.nvim_strwidth(icon))) .. line
      end
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
      vim.api.nvim_buf_set_extmark(buf, ctx.ns, 0, 0, { end_col = #icon, hl_group = ctx.hl.icon })
    end,
  },
  picker = {
    enabled = true,
    ui_select = true, -- also handles vim.ui.select menus
    -- palette.lua  lua/core  : names line up in one column, the folder in grey
    formatters = { file = { filename_first = true } },
    icons = {
      -- Git is a letter, a problem is a dot (in its severity colour)
      git = {
        staged = "✓", added = "A", deleted = "D", ignored = " ",
        modified = "M", renamed = "R", unmerged = "!", untracked = "U",
      },
      diagnostics = { Error = "● ", Warn = "● ", Hint = "● ", Info = "● " },
    },
    sources = {
      -- Just the tree: the search box (and its counter) appears when you press /
      explorer = {
        layout = { preset = "sidebar", preview = false, hidden = { "input" } },
        -- snacks binds <C-b> to "scroll preview up" in lists: here it toggles too
        -- (w.explorer marks its windows for core/autocmds.lua and the cursor
        -- painter below; cursorlineopt=number: no row band in the tree)
        win = {
          list = { keys = { ["<c-b>"] = "close" }, w = { explorer = true }, wo = { cursorlineopt = "number" } },
          input = { keys = { ["<c-b>"] = { "close", mode = { "n", "i" } } }, w = { explorer = true } },
        },
      },
    },
  },
  quickfile = { enabled = true },
  scroll = { enabled = true },
  words = { enabled = true, debounce = 200 },
  zen = { enabled = true },
}

-- `Snacks` is a global created by the plugin
local map = vim.keymap.set

-- Line numbers (grep, references, diagnostics) move from "file:12:5" to a
-- grey column on the right, like the keys in the palette and times on the
-- start screen. Wraps snacks' own filename formatter.
local filename = Snacks.picker.format.filename
Snacks.picker.format.filename = function(item, picker)
  local pos = item.pos
  -- (not diagnostics: their file name comes after the message)
  if not (pos and pos[1] > 0) or picker.opts.format == "diagnostic" then
    return filename(item, picker)
  end
  item.pos = nil -- snacks' own formatter, minus the ":12:5" suffix
  local ret = filename(item, picker)
  item.pos = pos
  ret[#ret + 1] = {
    col = 0,
    virt_text = { { "  " .. pos[1] .. " ", "SnacksPickerRow" } }, -- the gap keeps it off the text
    virt_text_pos = "right_align",
    hl_mode = "combine",
  }
  return ret
end

-- Find
map("n", "<leader>ff", function() Snacks.picker.files() end, { desc = "Find files" })
map("n", "<leader>fa", function() Snacks.picker.files { hidden = true, ignored = true } end, { desc = "Find all files" })
map("n", "<leader>fw", function() Snacks.picker.grep() end, { desc = "Live grep" })
map({ "n", "x" }, "<leader>fW", function() Snacks.picker.grep_word() end, { desc = "Grep word / selection" })
map("n", "<leader>fb", function() Snacks.picker.buffers() end, { desc = "Buffers" })
map("n", "<leader>fo", function() Snacks.picker.recent() end, { desc = "Recent files" })
map("n", "<leader>fz", function() Snacks.picker.lines() end, { desc = "Search buffer" })
map("n", "<leader>fk", function() Snacks.picker.keymaps() end, { desc = "Keymaps" })
map("n", "<leader>fh", function() Snacks.picker.help() end, { desc = "Help pages" })
map("n", "<leader>fr", function() Snacks.picker.resume() end, { desc = "Resume picker" })
map("n", "<leader>fc", function() Snacks.picker.files { cwd = vim.fn.stdpath "config" } end, { desc = "Config files" })
map("n", "<leader>th", function() Snacks.picker.colorschemes { title = "Themes" } end, { desc = "Change theme" })

-- History
map("n", "<leader>hh", function() Snacks.picker.command_history() end, { desc = "Command history" })
map("n", "<leader>hn", function() Snacks.picker.notifications() end, { desc = "Notifications" })
map("n", "<leader>hu", function() Snacks.picker.undo() end, { desc = "Undo history" })
map("n", "<leader>hy", function()
  local history = Snacks.notifier.get_history()
  if #history == 0 then -- # = length
    return util.notify("No notifications to copy", vim.log.levels.WARN, "Notifications")
  end
  local last = history[#history] -- Lua lists start at 1
  vim.fn.setreg("+", string.format("%s: %s", last.title or "Notification", last.msg))
  util.notify("Copied last notification", nil, "Notifications")
end, { desc = "Copy last notification" })

-- Diagnostics
map("n", "<leader>ds", function() Snacks.picker.diagnostics_buffer() end, { desc = "Buffer diagnostics" })
map("n", "<leader>dD", function() Snacks.picker.diagnostics() end, { desc = "Workspace diagnostics" })

-- Explorer
map("n", "<C-b>", function() Snacks.explorer() end, { desc = "Toggle explorer" })

map("n", "<C-f>", function() Snacks.explorer.reveal() end, { desc = "Reveal file in explorer" })

-- Explorer cursor: no row band (cursorlineopt above). The file under the
-- cursor takes the accent and its own branch (├╴ └╴) the indent-scope
-- colour; parent levels stay plain. Painted at draw time, so it follows
-- every move and re-render.
do
  local ns = vim.api.nvim_create_namespace "user_explorer_cursor"
  local function paint(buf, row, col, end_col, group)
    vim.api.nvim_buf_set_extmark(buf, ns, row, col, { end_col = end_col, hl_group = group, priority = 5000, ephemeral = true })
  end
  vim.api.nvim_set_decoration_provider(ns, {
    on_win = function(_, win, buf)
      return vim.w[win].explorer == true and vim.bo[buf].filetype == "snacks_picker_list"
    end,
    on_line = function(_, win, buf, row)
      if row ~= vim.api.nvim_win_get_cursor(win)[1] - 1 then
        return
      end
      local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
      local tree_end, name = 0, nil
      for _, m in ipairs(vim.api.nvim_buf_get_extmarks(buf, -1, { row, 0 }, { row, -1 }, { details = true })) do
        local col, d = m[3], m[4]
        if d.hl_group == "SnacksPickerTree" and d.end_col then
          tree_end = d.end_col
          -- plain finds: a [├└] class would match bytes of │ too
          local at = line:sub(col + 1, d.end_col):find("├", 1, true) or line:sub(col + 1, d.end_col):find("└", 1, true)
          if at then paint(buf, row, col + at - 1, d.end_col, "SnacksIndentScope") end
        elseif d.hl_group and d.end_col and col >= tree_end and (not name or col < name[1]) then
          name = { col, d.end_col }
        end
      end
      if name then paint(buf, row, name[1], name[2], "SnacksExplorerCursor") end
    end,
  })
end

-- Git
map("n", "<leader>gg", function() Snacks.lazygit() end, { desc = "LazyGit" })
map("n", "<leader>gl", function() Snacks.picker.git_log_file() end, { desc = "Git log (file)" })
map({ "n", "x" }, "<leader>go", function() Snacks.gitbrowse() end, { desc = "Open on GitHub" })

-- Buffers, terminal, zen
map("n", "<leader>x", function() Snacks.bufdelete() end, { desc = "Close buffer" })
map({ "n", "t" }, "<C-\\>", function() Snacks.terminal() end, { desc = "Toggle terminal" })
-- Keep Neovim's own <C-\><C-n> (leave terminal mode) and <C-\><C-o> (one
-- normal command) working: without these, <C-\> fires the toggle at once
map("t", "<C-\\><C-n>", "<C-\\><C-n>", { desc = "Leave terminal mode" })
map("t", "<C-\\><C-o>", "<C-\\><C-o>", { desc = "Run one normal command" })
map("n", "<leader>z", function() Snacks.zen() end, { desc = "Zen mode" })

-- Word references (v:count1 = count typed before the key, default 1)
map({ "n", "t" }, "]w", function() Snacks.words.jump(vim.v.count1) end, { desc = "Next reference" })
map({ "n", "t" }, "[w", function() Snacks.words.jump(-vim.v.count1) end, { desc = "Previous reference" })
map("n", "<leader>tw", function()
  util.toggle("Word references", Snacks.words.is_enabled, function(on)
    if on then Snacks.words.enable() else Snacks.words.disable() end
  end)
end, { desc = "Toggle word references" })

-- <leader>fd: pick a top-level folder (with preview), then find files inside it

---@param path string
---@return string
local function dir_listing(path)
  local lines = {}
  for name, kind in vim.fs.dir(path) do -- iterator loop, like for...of
    table.insert(lines, (kind == "directory" and " " or "  ") .. name)
  end
  table.sort(lines)
  return table.concat(lines, "\n")
end

map("n", "<leader>fd", function()
  local cwd = vim.uv.cwd() or "."
  local items = {}
  for name, kind in vim.fs.dir(cwd) do
    if kind == "directory" and name ~= ".git" then -- ~= is "not equal"
      local path = vim.fs.joinpath(cwd, name)
      table.insert(items, { text = name, dir = path, preview = { text = dir_listing(path) } })
    end
  end
  table.sort(items, function(a, b) return a.text < b.text end)

  Snacks.picker {
    title = "Browse folders",
    items = items,
    format = "text",
    preview = "preview", -- shows item.preview.text
    confirm = function(picker, item)
      picker:close() -- `:` passes picker as self, like this.close()
      if item then
        Snacks.picker.files { cwd = item.dir, title = "Files in " .. item.text }
      end
    end,
  }
end, { desc = "Browse folders" })
