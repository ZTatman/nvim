-- Which servers to run + settings overrides. Read by lsp/init.lua.
-- Add a language: put its name (see :h lspconfig-all) in M.servers
-- and its Mason package in M.mason_packages.

local M = {}

-- Only overrides; nvim-lspconfig supplies cmd, filetypes and root markers
M.servers = {
  ts_ls = {},
  html = {},
  cssls = {},
  tailwindcss = {},
  eslint = {
    settings = { workingDirectory = { mode = "auto" } },
  },
  pyright = {
    settings = {
      python = {
        analysis = {
          autoSearchPaths = true,
          diagnosticMode = "workspace",
          typeCheckingMode = "basic",
          useLibraryCodeForTypes = true,
        },
      },
    },
  },
  clangd = {},
  lua_ls = { -- completion + docs for vim.* while editing this config
    settings = {
      Lua = {
        runtime = { version = "LuaJIT" },
        workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
        hint = { enable = true },
      },
    },
  },
}

-- Mason package names (they differ from the server names above)
M.mason_packages = {
  "typescript-language-server",
  "html-lsp",
  "css-lsp",
  "tailwindcss-language-server",
  "eslint-lsp",
  "pyright",
  "clangd",
  "lua-language-server",
  "prettier",
  "stylua",
  "black",
  "clang-format",
}

return M
