-- Shared helpers. Usage: local util = require "core.util"
-- Module pattern: build a table M, return it. :h lua-guide-modules

local M = {}

---@param msg string
---@param level? integer vim.log.levels.* (default INFO)
---@param title? string
function M.notify(msg, level, title)
  vim.notify(msg, level or vim.log.levels.INFO, { title = title or "Neovim" })
end

--- Run a shell command in a terminal split at the bottom.
---@param cmd string
---@param height? integer default 15
function M.run_in_split(cmd, height)
  vim.cmd("botright " .. (height or 15) .. "new")
  vim.fn.jobstart(cmd, { term = true })
end

--- Flip a setting and show its new state.
---@param name string
---@param get fun(): boolean
---@param set fun(enabled: boolean)
function M.toggle(name, get, set)
  local enabled = not get()
  set(enabled)
  M.notify(
    name .. (enabled and " enabled" or " disabled"),
    enabled and vim.log.levels.INFO or vim.log.levels.WARN,
    name
  )
end

return M
