-- Breadcrumb winbar: where you are, at the top of each file window.
--
--   lua › core › 󰢱 winbar.lua ● › 󰊕 M.render                   ✓ Saved
--
-- Folders dim, file name bold (an accent dot while unsaved), then the
-- function/class the cursor is in (from treesitter) with its kind's icon,
-- coloured like completion. Right side: "Saved" for a moment after :w, or
-- "Read-only". Unfocused windows show the same line, all dimmed.
-- :h 'winbar'  :h stl-%{

local M = {}

local SAVED_FOR_MS = 2500 -- how long "Saved" stays after :write
local MAX_DIRS = 3 -- deeper paths start with "…"
local SEP = " › "

-- Node types that name a scope worth showing, across common languages,
-- with the LSP kind whose icon and colour they get (core/palette.lua Kind*)
local SCOPE_TYPES = {
  function_declaration = "Function",
  function_definition = "Function",
  local_function = "Function",
  method_declaration = "Method",
  method_definition = "Method",
  method = "Method",
  arrow_function = "Function",
  function_expression = "Function",
  func_literal = "Function",
  class_declaration = "Class",
  class_definition = "Class",
  class = "Class",
  struct_item = "Struct",
  impl_item = "Class",
  function_item = "Function",
  mod_item = "Module",
  interface_declaration = "Interface",
  type_alias_declaration = "TypeParameter",
}

-- Parents that give an anonymous function its name: `local f = function`, `foo: () =>`
local NAMING_PARENTS = {
  variable_declarator = "name",
  assignment_statement = "name",
  field = "name",
  pair = "key",
  public_field_definition = "name",
  assignment_expression = "left",
}

---@param s string
local function esc(s)
  return (s:gsub("%%", "%%%%"))
end

---@param group string
---@param text string
local function hl(group, text)
  return "%#" .. group .. "#" .. esc(text)
end

--- Name of a scope node: its own `name` field, or the variable it's assigned to.
---@param node TSNode
---@param buf integer
---@return string?
local function scope_name(node, buf)
  local name = node:field("name")[1]
  if not name then
    local parent = node:parent()
    local field = parent and NAMING_PARENTS[parent:type()]
    if parent and parent:type() == "expression_list" then -- Lua: `M.f = function`
      parent = parent:parent()
      field = parent and NAMING_PARENTS[parent:type()]
    end
    name = field and parent:field(field)[1]
    if not name and parent and parent:type() == "assignment_statement" then
      name = parent:named_child(0) -- Lua keeps the targets in an unnamed variable_list
    end
    if name and name:type() == "variable_list" then
      name = name:named_child(0)
    end
  end
  if not name then
    return nil
  end
  local text = vim.treesitter.get_node_text(name, buf):gsub("%s+", " ")
  -- Count characters, not bytes, so a cut never splits a multibyte letter
  return vim.fn.strchars(text) > 40 and vim.fn.strcharpart(text, 0, 39) .. "…" or text
end

--- Scopes around the cursor, outermost first (at most 2).
---@param win integer
---@param buf integer
---@return {name:string, kind:string}[]
local function scopes(win, buf)
  if not vim.treesitter.highlighter.active[buf] then
    return {}
  end
  local cursor = vim.api.nvim_win_get_cursor(win)
  local ok, node = pcall(vim.treesitter.get_node, {
    bufnr = buf,
    pos = { cursor[1] - 1, cursor[2] },
    ignore_injections = true,
  })
  local found = {}
  while ok and node do
    local kind = SCOPE_TYPES[node:type()]
    if kind then
      local name = scope_name(node, buf)
      if name then
        table.insert(found, 1, { name = name, kind = kind })
      end
    end
    node = node:parent()
  end
  return vim.list_slice(found, math.max(1, #found - 1))
end

---@param buf integer
local function state(buf)
  local bo = vim.bo[buf]
  if bo.modified then
    return "" -- shown as a dot after the file name instead
  end
  if bo.readonly or not bo.modifiable then
    return "Read-only"
  end
  local saved = vim.b[buf].winbar_saved_at
  if saved and vim.uv.now() - saved < SAVED_FOR_MS then
    return "✓ Saved"
  end
  return ""
end

--- Called from 'winbar' via %{%...%}; current window = the one being drawn.
function M.render()
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  local active = tostring(win) == vim.g.actual_curwin
  -- Unfocused windows use plain WinBarNC for everything
  local function part(group, text)
    return active and hl(group, text) or esc(text)
  end

  local name = vim.api.nvim_buf_get_name(buf)
  local out = { " " }
  if name == "" then
    table.insert(out, part("WinBarFile", "Untitled"))
  else
    local rel = vim.fn.fnamemodify(name, ":~:.")
    local dirs = vim.split(rel, "/", { trimempty = true })
    local file = table.remove(dirs) or rel -- "/" or "cwd/" leave no parts
    if #dirs > MAX_DIRS then
      dirs = vim.list_extend({ "…" }, vim.list_slice(dirs, #dirs - MAX_DIRS + 1))
    end
    for _, dir in ipairs(dirs) do
      table.insert(out, part("WinBarPath", dir .. SEP))
    end
    local ok, icon, icon_hl = pcall(MiniIcons.get, "file", name)
    if ok and icon then
      table.insert(out, part(M.icon_group(icon_hl), icon .. " "))
    end
    table.insert(out, part("WinBarFile", file))
  end
  -- Unsaved: a dot beside the name, as Mac apps mark an edited document
  if vim.bo[buf].modified then
    table.insert(out, part("WinBarModified", " ●"))
  end

  for _, scope in ipairs(scopes(win, buf)) do
    local ok, icon = pcall(MiniIcons.get, "lsp", scope.kind)
    local mark = ok and icon and part(M.icon_group("Kind" .. scope.kind), icon .. " ") or ""
    table.insert(out, part("WinBarPath", SEP) .. mark .. part("WinBarScope", scope.name))
  end

  -- %< truncates the path first in narrow windows; %= pushes state right
  table.insert(out, 2, "%<")
  -- Leading space keeps the state off the file name once %< has truncated
  local s = state(buf)
  table.insert(out, "%=" .. part("WinBarPath", s ~= "" and " " .. s or s) .. " ")
  return table.concat(out)
end

-- Icon highlights only carry fg; give them the winbar background
local icon_groups = {}
---@param from string
function M.icon_group(from)
  local name = "WinBarIcon_" .. from
  if not icon_groups[name] then
    local fg = vim.api.nvim_get_hl(0, { name = from, link = false }).fg
    vim.api.nvim_set_hl(0, name, { fg = fg, bg = require("core.palette").colors.base })
    icon_groups[name] = true
  end
  return name
end

local function set_highlights()
  local c = require("core.palette").colors
  if not c.bg then
    return
  end
  icon_groups = {} -- rebuilt lazily for the new theme
  vim.api.nvim_set_hl(0, "WinBar", { fg = c.fg, bg = c.base })
  vim.api.nvim_set_hl(0, "WinBarNC", { fg = c.muted, bg = c.inactive or c.base })
  vim.api.nvim_set_hl(0, "WinBarPath", { fg = c.muted, bg = c.base })
  vim.api.nvim_set_hl(0, "WinBarFile", { fg = c.fg, bg = c.base, bold = true })
  vim.api.nvim_set_hl(0, "WinBarScope", { fg = c.fg, bg = c.base })
  vim.api.nvim_set_hl(0, "WinBarModified", { fg = c.accent, bg = c.base })
end

local EXPR = "%{%v:lua.require'core.winbar'.render()%}"

-- Only normal file windows get a winbar: not floats, terminals, pickers, help
---@param win integer
local function update(win)
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  local buf = vim.api.nvim_win_get_buf(win)
  local show = vim.api.nvim_win_get_config(win).relative == ""
    and vim.bo[buf].buftype == ""
    and vim.bo[buf].filetype ~= "snacks_dashboard"
  local want = show and EXPR or ""
  if vim.wo[win].winbar ~= want then
    vim.wo[win].winbar = want
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("core_winbar", { clear = true })

  vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType", "TermOpen", "WinNew" }, {
    group = group,
    callback = function(args)
      for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
        update(win)
      end
    end,
  })

  -- `:vnew | setlocal buftype=nofile` turns a shown buffer into a scratch one
  vim.api.nvim_create_autocmd("OptionSet", {
    group = group,
    pattern = "buftype",
    callback = function()
      for _, win in ipairs(vim.fn.win_findbuf(vim.api.nvim_get_current_buf())) do
        update(win)
      end
    end,
  })

  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = function(args)
      vim.b[args.buf].winbar_saved_at = vim.uv.now()
      vim.cmd "redrawstatus!"
      vim.defer_fn(function()
        vim.cmd "redrawstatus!"
      end, SAVED_FOR_MS + 50)
    end,
  })

  vim.api.nvim_create_autocmd("User", { group = group, pattern = "PaletteChanged", callback = set_highlights })
  set_highlights()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    update(win)
  end
end

return M
