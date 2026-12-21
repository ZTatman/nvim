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
    -- Use the project's own Python, so its packages (Django, ...) resolve.
    -- Pyright doesn't look for a virtualenv by itself the way VS Code does:
    -- take .venv (uv's default) or venv in the project root, else an activated
    -- one ($VIRTUAL_ENV). The project's own comes first, so a venv left active
    -- from another project can't win.
    on_init = function(client)
      local root = client.root_dir or vim.fn.getcwd()
      local venvs = { vim.fs.joinpath(root, ".venv"), vim.fs.joinpath(root, "venv") }
      if vim.env.VIRTUAL_ENV then table.insert(venvs, vim.env.VIRTUAL_ENV) end
      for _, venv in ipairs(venvs) do
        local python = vim.fs.joinpath(venv, "bin", "python")
        if vim.fn.executable(python) == 1 then
          client.settings.python.pythonPath = python
          client:notify("workspace/didChangeConfiguration", { settings = nil })
          return
        end
      end
    end,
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
