require "nvchad.mappings"

-- ============================================================================
-- Setup
-- ============================================================================

local fn = require "functions"
local map = vim.keymap.set
--
-- -- ============================================================================
-- -- Basic Editing
-- -- ============================================================================
--
-- -- Insert mode escape
-- map("i", "<C-space>", "<ESC>", { desc = "Escape to Normal Mode" })
--
-- -- Save
map({ "n", "i" }, "<C-s>", "<cmd>w<cr>", { desc = "Save File" })
--
-- -- Undo/Redo
map({ "n", "i" }, "<C-z>", "<cmd>u<cr>", { desc = "Undo" })
map({ "n", "i" }, "<C-S-z>", "<cmd>redo<cr>", { desc = "Redo" })
--
-- -- Select all
-- map("n", "<C-a>", "ggVG", { desc = "Select All" })
--
-- -- ============================================================================
-- -- LSP & Code Navigation
-- -- ============================================================================
--
-- -- Native LSP
map("n", "gd", "<cmd>Lspsaga goto_definition<cr>", { desc = "Go to Definition" })
map("n", "gi", vim.lsp.buf.implementation, { desc = "Go to Implementation" })
map("n", "gr", function()
  require("telescope.builtin").lsp_references()
end, { desc = "Go to References" })
map("n", "K", "<cmd>Lspsaga hover_doc<CR>", { desc = "Hover Documentation" })
--
-- map("n", "<leader>ds", "<cmd>Lspsaga outline<CR>", { desc = "Document Symbols" })
--
-- -- Lspsaga
-- map("n", "gh", function()
--   require("telescope.builtin").lsp_document_symbols()
-- end, { desc = "Symbol Finder" })
map("n", "gp", "<cmd>Lspsaga peek_definition<CR>", { desc = "Peek Definition" })
map("n", "gy", "<cmd>Lspsaga peek_type_definition<CR>", { desc = "Peek Type Definition" })
-- map("n", "<leader>rn", "<cmd>Lspsaga rename<CR>", { desc = "Rename Symbol" })
-- map("n", "<leader>aa", "<cmd>Lspsaga code_action<CR>", { desc = "Code Action" })
--
-- -- Diagnostics Navigation
map("n", "[d", "<cmd>Lspsaga diagnostic_jump_prev<CR>", { desc = "Previous Diagnostic" })
map("n", "]d", "<cmd>Lspsaga diagnostic_jump_next<CR>", { desc = "Next Diagnostic" })
-- map("n", "<leader>dl", "<cmd>Lspsaga show_line_diagnostics<CR>", { desc = "Show Line Diagnostics" })
-- map("n", "<leader>db", "<cmd>Lspsaga show_buf_diagnostics<CR>", { desc = "Show Buffer Diagnostics" })
--
-- -- Trouble Diagnostics
map("n", "<leader>ds", "<cmd>Trouble diagnostics toggle focus=true filter.buf=0<cr>", { desc = "Buffer Diagnostics" })
-- map("n", "<leader>dD", "<cmd>Trouble diagnostics toggle focus=true<cr>", { desc = "Workspace Diagnostics" })
--
-- -- LSP Info
-- map("n", "<leader>ai", "<cmd>LspInfo<cr>", { desc = "LSP Info" })
--
-- -- ============================================================================
-- -- Buffer Navigation
-- -- ============================================================================
--
-- map("n", "[t", "<cmd>bp<cr>", { desc = "Previous Buffer" })
-- map("n", "]t", "<cmd>bn<cr>", { desc = "Next Buffer" })
-- map("n", "bf", "<cmd>bfirst<cr>", { desc = "First Buffer" })
-- map("n", "bl", "<cmd>blast<cr>", { desc = "Last Buffer" })
-- map("n", "<leader>fb", function()
--   require("telescope.builtin").buffers()
-- end, { desc = "Buffers" })
--
-- -- ============================================================================
-- -- File Explorer (NvimTree)
-- -- ============================================================================
--
map("n", "<C-b>", "<cmd>NvimTreeToggle<cr>", { desc = "Toggle File Explorer" })
map("n", "<C-f>", "<cmd>NvimTreeFindFile<cr>", { desc = "Find File in Explorer" })
--
-- -- ============================================================================
-- -- File Operations
-- -- ============================================================================

local actions = require "telescope.actions"
local action_state = require "telescope.actions.state"
local pickers = require "telescope.pickers"
local finders = require "telescope.finders"
local previewers = require "telescope.previewers"
local conf = require("telescope.config").values

-- Previewer that shows folder contents
local function folder_previewer(filepath, bufnr)
  local handle = vim.uv.fs_scandir(filepath)
  if not handle then
    return
  end

  local lines = {}
  while true do
    local name, type = vim.uv.fs_scandir_next(handle)
    if not name then
      break
    end
    table.insert(lines, (type == "directory" and "[D] " or "     ") .. name)
  end

  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
end

local function list_top_level_dirs()
  local dirs = {}
  local cwd = vim.uv.cwd()
  if not cwd then
    return dirs
  end

  for name, type in vim.fs.dir(cwd) do
    if type == "directory" then
      table.insert(dirs, name)
    end
  end

  table.sort(dirs)
  return dirs
end

vim.keymap.set("n", "<leader>fd", function()
  pickers
    .new({}, {
      prompt_title = "Browse Folders",
      finder = finders.new_table({
        results = list_top_level_dirs(),
      }),
      sorter = conf.file_sorter {},
      previewer = previewers.new_buffer_previewer {
        define_preview = function(self, entry)
          folder_previewer(entry[1], self.state.bufnr)
        end,
      },
      attach_mappings = function(prompt_bufnr, _map)
        local function browse_folder()
          local selection = action_state.get_selected_entry()
          if not selection then
            return
          end
          actions.close(prompt_bufnr)

          require("telescope.builtin").find_files {
            prompt_title = "Files in " .. selection[1],
            cwd = selection[1],
            previewer = previewers.cat.new {},
          }
        end

        _map("i", "<CR>", browse_folder)
        _map("n", "<CR>", browse_folder)
        return true
      end,
    })
    :find()
end)

-- map("n", "<leader>ff", function()
--   require("telescope.builtin").find_files()
-- end, { desc = "Find Files" })
-- map("n", "<leader>fr", function()
--   require("telescope.builtin").oldfiles()
-- end, { desc = "Recent Files" })
-- map("n", "<leader>fg", function()
--   require("telescope.builtin").git_files()
-- end, { desc = "Git Files" })
-- map("n", "<leader>ft", function()
--   local filetype = vim.bo.filetype
--   fn.notify(filetype ~= "" and filetype or "No filetype detected", vim.log.levels.INFO, "Filetype")
-- end, { desc = "Show Filetype" })
--
-- -- ============================================================================
-- -- Copy Operations (Yank)
-- -- ============================================================================

map("n", "<leader>yf", "<cmd>let @+ = expand('%:t')<cr>", { desc = "Copy File Name" })
map("n", "<leader>yr", "<cmd>let @+ = expand('%')<cr>", { desc = "Copy Relative Path" })
map("n", "<leader>yp", "<cmd>let @+ = expand('%:p')<cr>", { desc = "Copy Absolute Path" })

-- -- ============================================================================
-- -- Code Execution
-- -- ============================================================================
--
map("n", ";jr", function()
  vim.cmd "w"
  local file_path = vim.fn.expand "%:p"
  require("nvchad.term").runner({
    cmd = "node " .. vim.fn.shellescape(file_path),
    pos = "sp",
    id = "js_runner",
    clear_cmd = "clear; echo 'Running: " .. vim.fn.expand "%:t" .. "'; "
  })
  fn.notify("Running " .. vim.fn.expand "%:p", vim.log.levels.INFO, "JavaScript Runner")
end, { desc = "Run JavaScript file" })

map("n", ";tc", function()
  vim.cmd "w"
  local file_path = vim.fn.expand "%:p"
  require("nvchad.term").runner({
    cmd = "tsc " .. vim.fn.shellescape(file_path),
    pos = "sp",
    id = "tsc_runner",
    clear_cmd = "clear; echo 'Running: " .. vim.fn.expand "%:t" .. "'; "
  })
  fn.notify("Running " .. vim.fn.expand "%:p", vim.log.levels.INFO, "TypeScript Compiler")
end, { desc = "Compile TypeScript file" })
--
-- -- ============================================================================
-- -- Live Preview
-- -- ============================================================================
--
-- map("n", "<leader>vp", function()
--   vim.cmd "LivePreview start"
--   fn.notify("Live Preview started at http://localhost:5500", vim.log.levels.INFO, "Live Preview", 3000)
-- end, { desc = "Start Live Preview" })
--
-- map("n", "<leader>vP", function()
--   vim.cmd "LivePreview close"
--   fn.notify("Live Preview server closed", vim.log.levels.WARN, "Live Preview")
-- end, { desc = "Close Live Preview" })
--
-- map("n", "<leader>vf", "<cmd>LivePreview pick<cr>", { desc = "Pick File to Preview" })
--
-- -- ============================================================================
-- -- Git Operations
-- -- ============================================================================
--
-- -- Note: Most git keymaps are defined in plugins/init.lua (gitsigns)
-- -- We'll update those to use consistent prefixes
-- map({ "n", "v" }, "<leader>gb", function()
--   require("snacks").gitbrowse()
-- end, { desc = "Git Browse" })
--
map("n", "<leader>gg", function()
  require("snacks").lazygit.open()
end, { desc = "LazyGit" })
--
-- -- ============================================================================
-- -- Word Navigation & References
-- -- ============================================================================
--
map({ "n", "t" }, "]w", function()
  require("snacks").words.jump(vim.v.count1)
end, { desc = "Next Word Reference" })

map({ "n", "t" }, "[w", function()
  require("snacks").words.jump(-vim.v.count1)
end, { desc = "Previous Word Reference" })
--
map("n", "<leader>ws", function()
  local enabled = require("snacks").words.is_enabled()
  fn.notify(
    "Word module is " .. (enabled and "enabled" or "disabled"),
    enabled and vim.log.levels.INFO or vim.log.levels.WARN,
    "Word Module"
  )
end, { desc = "Check Word Status" })
--
-- -- ============================================================================
-- -- Multi-cursor
-- -- ============================================================================
--
-- map("n", "<leader>m", function()
--   vim.cmd("normal! viw")
--   vim.cmd("MCstart")
-- end, { desc = "Multi-cursor (Word)" })
--
-- map("v", "<leader>m", "<cmd>MCstart<cr>", { desc = "Multi-cursor (Selection)" })
--
-- -- ============================================================================
-- -- Search & Grep
-- -- ============================================================================
--
-- map("n", "<leader>sg", function()
--   require("telescope.builtin").live_grep()
-- end, { desc = "Grep" })
-- map("n", "<leader>sG", function()
--   require("telescope.builtin").grep_string()
-- end, { desc = "Grep Word" })
-- map("n", "<leader>sw", function()
--   require("telescope.builtin").grep_string({ search = vim.fn.expand("<cword>") })
-- end, { desc = "Grep Word" })
-- map("n", "<leader>sb", function()
--   require("telescope.builtin").current_buffer_fuzzy_find()
-- end, { desc = "Buffer Lines" })
-- map("n", "<leader>s/", function()
--   require("telescope.builtin").search_history()
-- end, { desc = "Search History" })
--
-- -- ============================================================================
-- -- History & Pickers
-- -- ============================================================================
--
map("n", "<leader>hh", function()
  require("telescope.builtin").command_history()
end, { desc = "Command History" })
--
-- Note: Telescope doesn't have a notifications picker, keeping snacks for this
map("n", "<leader>hn", function()
  require("snacks").picker.notifications()
end, { desc = "Notification History" })
--
map("n", "<leader>hy", function()
  local history = require("snacks").notifier.get_history()
  if #history > 0 then
    local last = history[#history]
    local text = string.format("[%s] %s: %s", last.level, last.title or "Notification", last.msg)
    vim.fn.setreg("+", text)
    fn.notify("Copied notification to clipboard", vim.log.levels.INFO, "Notification")
  else
    fn.notify("No notifications to copy", vim.log.levels.WARN, "Notification")
  end
end, { desc = "Copy Last Notification" })
--
map("n", "<leader>fk", function()
  require("telescope.builtin").keymaps()
end, { desc = "Show Keymaps" })
--
-- -- ============================================================================
-- -- Toggles
-- -- ============================================================================
--
-- -- Format on Save
local format_on_save = true
map("n", "<leader>tf", function()
  format_on_save = not format_on_save
  require("conform").setup {
    format_on_save = format_on_save and {
      timeout_ms = 500,
      lsp_fallback = true,
    } or false,
  }
  fn.notify(
    format_on_save and "Format on save enabled" or "Format on save disabled",
    format_on_save and vim.log.levels.INFO or vim.log.levels.WARN,
    "Format on Save"
  )
end, { desc = "Toggle Format on Save" })
--
-- -- Inlay Hints
map("n", "<leader>ih", function()
  local bufnr = vim.api.nvim_get_current_buf()
  local enabled = vim.lsp.inlay_hint.is_enabled { bufnr = bufnr }
  vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })
  fn.notify(
    not enabled and "Inlay hints enabled" or "Inlay hints disabled",
    not enabled and vim.log.levels.INFO or vim.log.levels.WARN,
    "Inlay Hints"
  )
end, { desc = "Toggle Inlay Hints" })
--
-- -- Word References
map("n", "<leader>tw", function()
  local enabled = require("snacks").words.is_enabled()
  if enabled then
    require("snacks").words.disable()
    fn.notify("Word references disabled", vim.log.levels.WARN, "Word Module")
  else
    require("snacks").words.enable()
    fn.notify("Word references enabled", vim.log.levels.INFO, "Word Module")
  end
end, { desc = "Toggle Word References" })
--
-- -- Smooth Scroll
-- local scroll_enabled = false
-- map("n", "<leader>os", function()
--   if scroll_enabled then
--     require("snacks").scroll.disable()
--     scroll_enabled = false
--     fn.notify("Smooth scrolling disabled", vim.log.levels.WARN, "Scroll")
--   else
--     require("snacks").scroll.enable()
--     scroll_enabled = true
--     fn.notify("Smooth scrolling enabled", vim.log.levels.INFO, "Scroll")
--   end
-- end, { desc = "Toggle Smooth Scroll" })
--
-- -- Picker (Telescope)
-- map("n", "<leader>op", function()
--   require("telescope.builtin").builtin()
-- end, { desc = "Telescope Pickers" })
--
-- -- Zen Mode
-- map("n", "<leader>oz", function()
--   require("snacks").zen()
-- end, { desc = "Toggle Zen Mode" })
--
-- -- ============================================================================
-- -- Terminal
-- -- ============================================================================
--
-- -- Default terminal (horizontal)
-- map("n", ";t", function()
--   require("toggleterm").toggle()
-- end, { desc = "Toggle Terminal" })
--
-- -- Floating terminal
-- map("n", ";tf", function()
--   fn.toggle_terminal("float")
-- end, { desc = "Toggle Floating Terminal" })
--
-- -- Horizontal terminal
-- map("n", ";th", function()
--   fn.toggle_terminal("horizontal", 15)
-- end, { desc = "Toggle Horizontal Terminal" })
--
-- -- Vertical terminal
-- map("n", ";tv", function()
--   fn.toggle_terminal("vertical", 80)
-- end, { desc = "Toggle Vertical Terminal" })
--
-- -- ============================================================================
-- -- Utilities
-- -- ============================================================================

map("n", ";l", "<cmd>Lazy<cr>", { desc = "Lazy Plugin Manager" })
map("n", ";lu", "<cmd>Lazy update<cr>", { desc = "Lazy Update" })
map("n", ";m", "<cmd>Mason<cr>", { desc = "Mason LSP Manager" })
map("n", ";mu", "<cmd>MasonUpdate<cr>", { desc = "Mason Update" })

-- -- ============================================================================
-- -- Which-Key
-- -- ============================================================================
--
map("n", "<leader>?", function()
  require("which-key").show { global = false }
end, { desc = "Show Buffer Keymaps" })
--
-- -- ============================================================================
-- -- Load which-key configuration after all keymaps are registered
-- -- ============================================================================
--
vim.schedule(function()
  require "configs.whichkey"
end)
