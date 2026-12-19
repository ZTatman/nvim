-- LSP: Mason installs, server startup, per-buffer setup. :h lsp-quickstart
-- Built-in keys: K hover, grn rename, gra action, grr refs, gri impl,
-- grt type def, gO symbols, ]d/[d diagnostics. :h lsp-defaults

local util = require "core.util"
local config = require "lsp.servers"

-- Mason puts its bin dir on PATH, so servers are found by name
require("mason").setup()

-- Install missing packages in the background (:Mason to watch)
local registry = require "mason-registry"
registry.refresh(function(ok)
  if not ok then
    return
  end
  vim.schedule(function() -- defer until UI calls are safe
    for _, name in ipairs(config.mason_packages) do
      local found, pkg = pcall(registry.get_package, name)
      if found and not pkg:is_installed() then
        util.notify("Installing " .. name, nil, "Mason")
        pkg:install()
      end
    end
  end)
end)

-- Merge overrides onto lspconfig defaults and auto-start by filetype. :h vim.lsp.config()
for name, overrides in pairs(config.servers) do
  vim.lsp.config(name, overrides)
  vim.lsp.enable(name)
end

-- Completion's grey kind column: a word you can read at a glance
local SHORT_KIND = {
  Function = "fn", Method = "method", Constructor = "new", Variable = "local", Field = "field",
  Property = "prop", Class = "class", Interface = "iface", Module = "module", Keyword = "keyword",
  Snippet = "snippet", Constant = "const", EnumMember = "enum", TypeParameter = "type", Text = "text",
}

-- Runs each time a server attaches to a buffer. :h LspAttach
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp_attach", { clear = true }),
  callback = function(args)
    local bufnr = args.buf
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client then
      return
    end

    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
    end

    -- Hover / signature with a size cap so long docs stay card-sized
    map("n", "K", function() vim.lsp.buf.hover { max_width = 80, max_height = 20 } end, "Hover docs")
    map("i", "<C-s>", function() vim.lsp.buf.signature_help { max_width = 80, max_height = 12 } end, "Signature help")

    map("n", "gd", function() Snacks.picker.lsp_definitions() end, "Go to definition")
    map("n", "gD", function() Snacks.picker.lsp_declarations() end, "Go to declaration")
    map("n", "grr", function() Snacks.picker.lsp_references() end, "References")
    map("n", "gi", function() Snacks.picker.lsp_implementations() end, "Go to implementation")
    map("n", "gy", function() Snacks.picker.lsp_type_definitions() end, "Go to type definition")
    map("n", "<leader>fs", function() Snacks.picker.lsp_symbols() end, "Symbols (file)")
    map("n", "<leader>fS", function() Snacks.picker.lsp_workspace_symbols() end, "Symbols (project)")
    map("n", "<leader>ca", vim.lsp.buf.code_action, "Code action")
    map("n", "<leader>cr", vim.lsp.buf.rename, "Rename symbol")

    map("n", "<leader>ih", function()
      util.toggle("Inlay hints", function()
        return vim.lsp.inlay_hint.is_enabled { bufnr = bufnr }
      end, function(on)
        vim.lsp.inlay_hint.enable(on, { bufnr = bufnr })
      end)
    end, "Toggle inlay hints")

    -- Native completion: snippets, auto-imports, popup on `.` etc. :h lsp-completion
    if client:supports_method "textDocument/completion" then
      vim.lsp.completion.enable(true, client.id, bufnr, {
        autotrigger = true,
        -- Each row: the kind's icon in its colour (the same colours as the
        -- breadcrumb and symbols picker), the name, then a short kind in grey.
        -- Labels are capped at 30 chars; params stay, telling overloads apart.
        convert = function(item)
          local name = item.label
          if vim.fn.strchars(name) > 30 then
            name = vim.fn.strcharpart(name, 0, 29) .. "…"
          end
          -- A number per the spec (some servers send a string); "Text" if unknown
          local kind = type(item.kind) == "number" and vim.lsp.protocol.CompletionItemKind[item.kind] or "Text"
          if kind == "Color" then -- keep Neovim's own swatch (■ in the colour itself)
            return { abbr = name, menu = "color" }
          end
          local ok, icon = pcall(MiniIcons.get, "lsp", kind)
          return {
            abbr = name,
            kind = ok and icon or "",
            kind_hlgroup = "Kind" .. kind,
            menu = SHORT_KIND[kind] or kind:lower(),
          }
        end,
      })
      -- The server's list only: buffer words (no kind) mixed in above it and
      -- doubled names like nvim_win_get_buf / nvim_win_get_buf(win)
      vim.bo[bufnr].complete = "o"
    end

    -- Color swatches for CSS/Tailwind (new API, so guarded)
    if client:supports_method "textDocument/documentColor" then
      pcall(vim.lsp.document_color.enable, true, bufnr, { style = "virtual" })
    end
  end,
})

require "lsp.completion"
