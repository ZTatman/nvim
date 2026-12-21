# Neovim config (0.13, vim.pack)

A lean config built on Neovim's own features: the built-in plugin manager (`vim.pack`), LSP client, completion, multicursor, commenting, and message UI. The plugin count dropped from 38 under NvChad to 12.

The old NvChad setup is in git history: `git show 3e84bab:_archive/nvchad/init.lua`.

## First run

```sh
brew upgrade neovim            # needs 0.13+   (check: nvim --version)
brew install tree-sitter-cli   # nvim-treesitter compiles parsers with it
nvim
```

1. vim.pack asks to install the plugins. Answer **y**.
2. Mason installs any missing language servers and formatters in the background. Run `:Mason` to watch.
3. Treesitter parsers compile in the background.
4. Run `;r` (`:restart`) once everything finishes, then `;h` (`:checkhealth`) and look for `ERROR` lines.

Optional cleanup: the old plugin files are still in `~/.local/share/nvim/lazy/` and `~/.local/share/nvim/base46/`. Once this config works, delete both.

## How it's organized

```
init.lua                  load order only, read this first
lua/
├── core/                 editor basics, no plugins required
│   ├── options.lua       :set options, including built-in completion
│   ├── autocmds.lua      event listeners (yank highlight, HTML autosave...)
│   ├── ui.lua            ui2 message UI + diagnostics look
│   ├── keymaps.lua       general keymaps (save, windows, runners...)
│   └── util.lua          shared helper functions (notify, toggle, run)
├── plugins/
│   ├── init.lua          THE PLUGIN LIST (vim.pack.add) + build hooks
│   ├── colorscheme.lua   one file per plugin: setup + its keymaps
│   ├── mini.lua
│   ├── snacks.lua
│   ├── treesitter.lua
│   ├── git.lua
│   ├── formatting.lua
│   ├── editing.lua
│   ├── live-preview.lua
│   └── which-key.lua
└── lsp/
    ├── init.lua          Mason, start servers, on-attach keymaps
    ├── servers.lua       WHICH servers + settings (pure data, edit this)
    └── completion.lua    Tab / Enter behavior in the completion menu
nvim-pack-lock.json       exact plugin versions (created by vim.pack; commit it)
```

Startup runs top to bottom:

```
init.lua
  │ 1  core.options / core.autocmds / core.ui     (no plugins needed)
  │ 2  plugins      → vim.pack.add installs + loads all 11
  │                 → plugins.colorscheme, plugins.mini, plugins.snacks ...
  │ 3  core.winbar / core.statusline / core.command_palette  (own UI, needs snacks)
  │ 4  lsp          → mason, servers, LspAttach, completion keys
  ▼ 5  core.keymaps (last, so these win)
```

**Where does a keymap live?** A plugin's keymaps live in that plugin's file. LSP keymaps live in `lsp/init.lua`. Everything else is in `core/keymaps.lua`. If you're lost, press `<leader><leader>` for the command palette (every action with its keys), `<leader>fk` to search every keymap, or press Space and wait for which-key.

## Common changes

| I want to... | Do this |
|---|---|
| Add a plugin | Add `gh "owner/repo",` to the list in `plugins/init.lua`, create `plugins/<name>.lua` with its `setup{}`, `require` it at the bottom of `plugins/init.lua`, then `;r` |
| Remove a plugin | Delete its line and its file, `;r`, then `:lua vim.pack.del { "repo-name" }` |
| Update plugins | `;pu`, review the summary, `:w` to apply (`:q` cancels) |
| Add a language server | Add it to `M.servers` and `M.mason_packages` in `lsp/servers.lua` |
| Add a formatter | Add it to `formatters_by_ft` in `plugins/formatting.lua` and to `M.mason_packages` |

## What replaced what

| Old plugin(s) | Now |
|---|---|
| lazy.nvim | `vim.pack` (built in) |
| nvim-cmp + 5 cmp sources + cmp_luasnip | Built-in completion: `'autocomplete'` + `vim.lsp.completion` |
| LuaSnip, friendly-snippets | LSP snippets expand natively (`vim.snippet`). Generic snippet packs are gone. |
| lspsaga.nvim | Built-in LSP keymaps + snacks picker + diagnostic float on `]d` |
| trouble.nvim | `<leader>ds` / `<leader>dD` diagnostic pickers |
| multicursors.nvim + hydra.nvim | Built-in multicursor (0.13) |
| telescope.nvim + plenary.nvim | snacks picker |
| nvim-tree.lua | snacks explorer (`<C-b>`) |
| indent-blankline | snacks indent |
| toggleterm.nvim | snacks terminal (`<C-\>`) |
| nvim-autopairs, nvim-web-devicons | mini.pairs, mini.icons |
| NvChad statusline/tabline/colorify | own statusline and breadcrumb winbar (`core/statusline.lua`, `core/winbar.lua`), LSP document colors |
| NvChad + base46 + ui + volt + menu + minty | gone; themes are vscode.nvim and minimal.nvim |

Still plugins, because nothing built in does the job: snacks, mini, which-key, nvim-treesitter (parser installer), nvim-lspconfig (server defaults), mason, conform, gitsigns, treesj, live-preview, vscode.nvim, minimal.nvim.

## Keymap cheat sheet

Leader is **Space**.

**Built in, no config needed**

| Keys | Action |
|---|---|
| `K` | Hover docs |
| `grn` / `gra` | Rename / code action |
| `grr` / `gri` / `grt` | References / implementation / type definition |
| `gO` | Document symbols |
| `]d` `[d` | Next/previous diagnostic (opens a float) |
| `gcc`, `gc{motion}` | Toggle comment |
| `v` then `an` / `in` | Grow / shrink selection by syntax node |
| `Q` or Ctrl+click | Add a cursor (multicursor) |
| `zq` | Add cursors at many matches |
| `]C` / `[C` | Move between cursors |
| `CTRL-L` | Finish multicursor, back to one cursor |
| `]b` `[b` | Next/previous buffer |

**This config**

| Keys | Action |
|---|---|
| `<leader><leader>` | Command palette: search every action, see its keys |
| `<leader>ff` / `fw` / `fb` / `fo` | Find files / grep / buffers / recent |
| `<leader>fd` | Browse folders, then find inside one |
| `<leader>fk` | Search all keymaps |
| `gd` `gy` `gi` | Definition / type definition / implementation (picker) |
| `<leader>ca` `<leader>cr` `<leader>cf` | Code action / rename / format |
| `<leader>ds` `<leader>dD` | Diagnostics: buffer / workspace |
| `<C-b>` `<C-f>` | Explorer toggle / reveal current file |
| `<C-\>` | Toggle terminal |
| `<leader>gg` | LazyGit |
| `]h` `[h`, `<leader>gs` `gr` `gh` | Git hunks: jump, stage, reset, preview |
| `<leader>u` | Undo tree (built in) |
| `<leader>m` `j` `s` | treesj toggle / join / split |
| `<leader>tf` `tw`, `<leader>ih` | Toggle format-on-save / word refs / inlay hints |
| `<Tab>` `<S-Tab>` | Completion menu: next/prev. Normal mode: next/prev buffer |
| `<CR>` | Accept the highlighted completion |
| `;jr` `;tc` | Run JS with node / compile TS with tsc |
| `;pu` `;m` `;r` `;h` | Update plugins / Mason / restart / health check |

## Lua crash course (just what this config uses)

Coming from JavaScript, most of Lua will feel familiar. These are the parts that trip people up.

**Variables and scope**
```lua
local name = "zach"   -- like `let`. ALWAYS use local; without it you make a global
name = name .. "!"    -- `..` joins strings (JS uses +)
```

**Tables are everything.** One structure plays the role of both arrays and objects.
```lua
local list = { "a", "b", "c" }        -- array: list[1] == "a"  (indexes start at 1!)
local obj  = { port = 5500, on = true } -- object: obj.port or obj["port"]
local both = { "<leader>f", group = "Find" } -- [1] and .group in one table
print(#list)                           -- length: 3
```

**Truthiness.** Only `nil` and `false` are falsy. `0` and `""` are **truthy**. That's why the config checks `vim.fn.pumvisible() == 1`: Vimscript functions return 1/0, never true/false.

**Operators that differ from JS**
| Lua | JS |
|---|---|
| `~=` | `!==` |
| `and` / `or` / `not` | `&&` / `\|\|` / `!` |
| `x or "default"` | `x ?? "default"` |
| `cond and a or b` | `cond ? a : b` (careful if `a` can be false/nil) |

**Functions are values**, just like JS:
```lua
local function add(a, b) return a + b end
vim.keymap.set("n", "<leader>x", function() print "hi" end) -- inline callback
```

**Calling with a single string or table can skip the parentheses:**
```lua
require "core.util"         -- same as require("core.util")
Snacks.picker.files { hidden = true }  -- same as files({ hidden = true })
```

**Modules.** A file returns a table; `require` gives you that table. Results are cached, so each file runs once.
```lua
-- lua/core/util.lua
local M = {}
function M.notify(msg) vim.notify(msg) end
return M

-- anywhere else
local util = require "core.util"   -- dots = folders under lua/
util.notify "hello"
```

**`.` vs `:`** `obj:method(x)` is shorthand for `obj.method(obj, x)`: it passes the object as `self` (Lua's `this`). Use `:` on objects (`picker:close()`, `client:supports_method(...)`) and `.` on plain module functions (`Snacks.picker.files()`).

**Loops**
```lua
for i, item in ipairs(list) do end  -- arrays, in order (like forEach with index)
for key, value in pairs(obj) do end -- every key (like Object.entries)
```

**Error handling.** `pcall(fn, args...)` works like try/catch and returns `ok, result_or_error`. The config uses it wherever something might not exist yet.

**The `vim` object**
| Use | For |
|---|---|
| `vim.o.number = true` | Options (`:set number`) |
| `vim.bo[buf].x` / `vim.wo.x` | Buffer-local / window-local options |
| `vim.g.x` | Global variables (`g:x`), often plugin settings |
| `vim.keymap.set(mode, keys, action, opts)` | Keymaps |
| `vim.api.nvim_create_autocmd(event, {...})` | Event listeners |
| `vim.cmd "write"` | Run any `:` command |
| `vim.fn.expand "%:p"` | Call any Vimscript function |

To experiment, run `:lua print(vim.o.tabstop)`, or `:=vim.o.tabstop` for short. Use `:help lua-guide` for the official tour. While you're editing this config, lua_ls (installed by Mason) gives you autocomplete and hover docs for every `vim.*` function. Press `K` on one.
