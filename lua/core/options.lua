-- Editor options. vim.o = :set, vim.opt = :set with list helpers. :h lua-guide-options

local o = vim.o

-- Line numbers
o.number = true
o.numberwidth = 2
o.cursorline = true
o.cursorlineopt = "number"
o.signcolumn = "no" -- git and diagnostics tint the line number instead

-- Indentation
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.softtabstop = 2
o.smartindent = true

-- Search
o.ignorecase = true
o.smartcase = true

-- Behavior
o.mouse = "a"
o.clipboard = "unnamedplus" -- use the macOS clipboard
o.undofile = true
o.updatetime = 250
o.timeoutlen = 400
o.splitbelow = true
o.splitright = true
o.confirm = true
o.whichwrap = "b,s,<,>,[,],h,l"

-- Look
o.termguicolors = true
o.laststatus = 3 -- single global statusline
o.showmode = false
o.ruler = false
o.fillchars = "eob: "
o.winborder = "solid" -- padded "card" floats; colours from core/palette.lua
o.cmdheight = 0 -- cmdline only shows when used (ui2 puts messages bottom right)
o.scrolloff = 6
-- c/C: no completion "match 1 of 47" messages; with cmdheight=0 they
-- covered the statusline (and its mode/recording pills) while typing
vim.opt.shortmess:append "sIcC"

-- Soft wrap at word boundaries; a wrapped line sits two columns further in.
-- An indent, not a "↳" marker: markers crowded narrow splits and showed up
-- inside floats (diagnostics, hover) too.
o.linebreak = true
o.breakindent = true
o.breakindentopt = "shift:2"

-- Folds come from treesitter (plugins/treesitter.lua); start fully open
o.foldlevel = 99
o.foldlevelstart = 99

-- Built-in completion. :h 'autocomplete'  :h 'complete'  :h 'completeopt'
o.autocomplete = true
o.complete = "o,.^10,w^5,b^5" -- LSP (omnifunc), then buffer words; ^N = max items
o.completeopt = "menuone,noselect,popup,fuzzy"
o.pumheight = 12
o.completeitemalign = "kind,abbr,menu" -- icon first, then the name, the kind word last
-- Completion menu border + width cap. pcall: newer options, skip if unsupported
pcall(function()
  o.pumborder = "solid" -- same card as every other float
  o.pummaxwidth = 50 -- name (max 30) + icon/kind always fit
end)
