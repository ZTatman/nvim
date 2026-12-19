-- snacks.nvim: picker, explorer, notifier, dashboard, terminal, lazygit, indent.
-- Docs: https://github.com/folke/snacks.nvim/tree/main/docs

local util = require "core.util"

require("snacks").setup {
  bigfile = { enabled = true },
  -- Custom sections: the default "startup" section needs lazy.nvim
  dashboard = {
    enabled = true,
    preset = {
      -- A quiet wordmark; the block-letter banner was the loudest thing on screen
      header = "neovim",
      -- Icons as escapes: pasted Nerd Font glyphs here were lost once and left blanks
      keys = {
        { icon = "\u{f002} ", key = "f", desc = "Find file", action = ":lua Snacks.picker.files()" },
        { icon = "\u{f022} ", key = "g", desc = "Grep", action = ":lua Snacks.picker.grep()" },
        { icon = "\u{f0c5} ", key = "r", desc = "Recent files", action = ":lua Snacks.picker.recent()" },
        { icon = "\u{f15b} ", key = "n", desc = "New file", action = ":enew" },
        { icon = "\u{f423} ", key = "c", desc = "Config", action = ":lua Snacks.picker.files { cwd = vim.fn.stdpath 'config' }" },
        { icon = "\u{f03d7} ", key = "u", desc = "Update plugins", action = ":lua vim.pack.update()" },
        { icon = "\u{f0ad} ", key = "m", desc = "Mason", action = ":Mason" },
        { icon = "\u{f426} ", key = "q", desc = "Quit", action = ":qa" },
      },
    },
    sections = {
      { section = "header" },
      { section = "keys", gap = 1, padding = 1 },
    },
  },
  explorer = { enabled = true },
  indent = { enabled = true },
  input = { enabled = true },
  notifier = { enabled = true, timeout = 3000, style = "minimal", top_down = false },
  picker = {
    enabled = true,
    ui_select = true, -- also handles vim.ui.select menus
    sources = {
      -- Just the tree: the search box (and its counter) appears when you press /
      explorer = { layout = { preset = "sidebar", preview = false, hidden = { "input" } } },
    },
  },
  quickfile = { enabled = true },
  scroll = { enabled = true },
  words = { enabled = true, debounce = 200 },
  zen = { enabled = true },
}

-- `Snacks` is a global created by the plugin
local map = vim.keymap.set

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
map("n", "<leader>th", function() Snacks.picker.colorschemes() end, { desc = "Colorschemes" })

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
