-- Plugin list, managed by the built-in vim.pack. :h vim.pack
--   Update: ;pu (then :w to apply)   Remove: delete the line, then :lua vim.pack.del { "name" }
--   Versions are pinned in nvim-pack-lock.json (commit it).

local function gh(repo)
  return "https://github.com/" .. repo
end

-- Build hooks; must be registered before vim.pack.add(). :h PackChanged
vim.api.nvim_create_autocmd("PackChanged", {
  group = vim.api.nvim_create_augroup("pack_hooks", { clear = true }),
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "nvim-treesitter" and kind == "update" then
      if not ev.data.active then
        vim.cmd.packadd "nvim-treesitter"
      end
      vim.cmd "TSUpdate"
    end
  end,
})

vim.pack.add {
  gh "Mofiqul/vscode.nvim", -- colorscheme (default)
  gh "Yazeed1s/minimal.nvim", -- colorschemes: minimal, minimal-base16
  gh "nvim-mini/mini.nvim", -- icons, pairs, surround, textobjects
  gh "folke/snacks.nvim", -- picker, explorer, notifier, dashboard, lazygit, indent
  gh "folke/which-key.nvim",
  { src = gh "nvim-treesitter/nvim-treesitter", version = "main" }, -- parser installer
  gh "neovim/nvim-lspconfig", -- server defaults
  gh "mason-org/mason.nvim", -- installs servers/formatters
  gh "stevearc/conform.nvim", -- formatting
  gh "lewis6991/gitsigns.nvim",
  gh "Wansmer/treesj", -- split/join blocks
  gh "brianhuster/live-preview.nvim",
}

-- Setup files. Colorscheme first; mini before snacks (icons).
require "plugins.colorscheme"
require "plugins.mini"
require "plugins.snacks"
require "plugins.treesitter"
require "plugins.git"
require "plugins.formatting"
require "plugins.editing"
require "plugins.live-preview"
require "plugins.which-key"
