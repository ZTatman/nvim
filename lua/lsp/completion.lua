-- Completion menu keys: Tab/S-Tab move (or jump snippet fields), CR accepts,
-- C-Space opens, C-e closes. Options are in core/options.lua. :h ins-completion

local map = vim.keymap.set

-- expr = true: the returned string is typed as keys.
-- pumvisible() returns 1/0, and 0 is truthy in Lua, hence `== 1`.
map({ "i", "s" }, "<Tab>", function()
  if vim.fn.pumvisible() == 1 then
    return "<C-n>"
  elseif vim.snippet.active { direction = 1 } then
    return "<Cmd>lua vim.snippet.jump(1)<CR>"
  end
  return "<Tab>"
end, { expr = true, desc = "Next item / snippet field" })

map({ "i", "s" }, "<S-Tab>", function()
  if vim.fn.pumvisible() == 1 then
    return "<C-p>"
  elseif vim.snippet.active { direction = -1 } then
    return "<Cmd>lua vim.snippet.jump(-1)<CR>"
  end
  return "<S-Tab>"
end, { expr = true, desc = "Previous item / snippet field" })

-- Accept a picked item (\25 = <C-y>), else let mini.pairs handle Enter.
-- Recipe from :h MiniPairs
map("i", "<CR>", function()
  if vim.fn.complete_info({ "selected" }).selected ~= -1 then
    return "\25"
  end
  return MiniPairs.cr()
end, { expr = true, replace_keycodes = false, desc = "Accept / newline" })

map("i", "<C-Space>", function()
  vim.lsp.completion.get()
end, { desc = "Trigger completion" })
