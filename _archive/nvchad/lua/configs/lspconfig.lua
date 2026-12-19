-- Keep NvChad's LSP defaults, then only add servers for the languages used here.
-- Server binaries are expected from Mason under stdpath("data") .. "/mason/bin".

require("nvchad.configs.lspconfig").defaults()

local function mason_cmd(bin, args)
  local path = vim.fn.stdpath "data" .. "/mason/bin/" .. bin
  if vim.fn.executable(path) == 1 then
    return vim.list_extend({ path }, args or {})
  end
end

local function enable(server, config)
  vim.lsp.config(server, config or {})
  vim.lsp.enable(server)
end

local web_filetypes = {
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
}

enable("clangd", {
  cmd = mason_cmd "clangd",
  filetypes = { "c", "cpp" },
  root_markers = { ".clangd", ".clang-tidy", ".clang-format", "compile_commands.json", "compile_flags.txt", ".git" },
})

enable("pyright", {
  cmd = mason_cmd("pyright-langserver", { "--stdio" }),
  filetypes = { "python" },
  root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git" },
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
})

enable("ts_ls", {
  cmd = mason_cmd("typescript-language-server", { "--stdio" }),
  filetypes = web_filetypes,
  root_markers = { "package.json", "tsconfig.json", "jsconfig.json", ".git" },
  init_options = { hostInfo = "neovim" },
})

enable("eslint", {
  cmd = mason_cmd("vscode-eslint-language-server", { "--stdio" }),
  filetypes = web_filetypes,
  root_markers = {
    "eslint.config.js",
    "eslint.config.mjs",
    "eslint.config.cjs",
    ".eslintrc",
    ".eslintrc.js",
    ".eslintrc.cjs",
    ".eslintrc.json",
    "package.json",
    ".git",
  },
  settings = {
    workingDirectory = { mode = "auto" },
  },
})

enable("html", {
  cmd = mason_cmd("vscode-html-language-server", { "--stdio" }),
  filetypes = { "html" },
})

enable("cssls", {
  cmd = mason_cmd("vscode-css-language-server", { "--stdio" }),
  filetypes = { "css", "scss", "less" },
})

enable("tailwindcss", {
  cmd = mason_cmd("tailwindcss-language-server", { "--stdio" }),
  filetypes = { "html", "css", "scss", "less", "javascriptreact", "typescriptreact" },
  root_markers = {
    "tailwind.config.js",
    "tailwind.config.cjs",
    "tailwind.config.mjs",
    "tailwind.config.ts",
    "postcss.config.js",
    "package.json",
    ".git",
  },
})
