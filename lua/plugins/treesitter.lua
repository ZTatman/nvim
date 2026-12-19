-- nvim-treesitter (main branch) installs parsers; highlighting is built in.
-- Needs `brew install tree-sitter-cli`. Docs: :h nvim-treesitter  :h treesitter

local parsers = {
  "html", "css", "scss", "javascript", "typescript", "tsx", "jsdoc", "json",
  "yaml", "toml", "graphql", "python", "c", "cpp", "lua", "luadoc", "vim",
  "vimdoc", "bash", "markdown", "markdown_inline", "regex", "gitcommit", "diff",
}

require("nvim-treesitter").install(parsers) -- async; skips installed ones

-- Enable highlighting, folds and indent for any filetype with a parser
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("treesitter_start", { clear = true }),
  callback = function(args)
    if not pcall(vim.treesitter.start, args.buf) then
      return -- no parser for this filetype
    end
    vim.wo.foldmethod = "expr"
    vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
    vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end,
})

-- Markdown code fences: map ```ts / ```sh to the right parser.
-- In 0.12+ each capture in `match` is a list of nodes. :h treesitter-directives
vim.treesitter.query.add_directive("set-lang-from-info-string!", function(match, _, bufnr, pred, metadata)
  local nodes = match[pred[2]]
  local node = nodes and nodes[#nodes]
  if not node then
    return
  end
  local alias = vim.treesitter.get_node_text(node, bufnr):lower()
  metadata["injection.language"] = vim.filetype.match { filename = "a." .. alias }
    or ({ sh = "bash", ts = "typescript", js = "javascript" })[alias]
    or alias
end, { force = true })
