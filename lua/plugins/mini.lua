-- mini.nvim: one plugin, many modules; each is off until setup(). :h mini.nvim

require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons() -- serve icons to plugins expecting nvim-web-devicons
MiniIcons.tweak_lsp_kind() -- icons in the completion menu's kind column

require("mini.statusline").setup()
require("mini.tabline").setup()
require("mini.pairs").setup() -- <CR> handling is in lsp/completion.lua
require("mini.surround").setup() -- sa/sd/sr; t = HTML tag. :h MiniSurround
require("mini.ai").setup() -- extra textobjects: if, aa, ... :h MiniAi
