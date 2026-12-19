return {
  -- mini.icons - Icon support for which-key and other plugins
  {
    "echasnovski/mini.icons",
    version = false,
    lazy = false,
    config = function()
      require("mini.icons").setup()
    end,
  },

  {
    "nvim-mini/mini.nvim",
    version = false,
    lazy = false,
  },

  -- Snacks
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      dashboard = {
        enabled = true,
      },
      notifier = {
        enabled = true,
        timeout = 3000,
      },
      lazygit = {
        enabled = true,
      },
      words = {
        enabled = true,
        config = {
          debounce = 200,            -- time in ms to wait before updating
          notify_jump = false,       -- show a notification when jumping
          notify_end = true,         -- show a notification when reaching the end
          foldopen = true,           -- open folds after jumping
          jumplist = true,           -- set jump point before jumping
          modes = { "n", "i", "c" }, -- modes to show references
          filter = function(buf)     -- what buffers to enable `snacks.words`
            return vim.g.snacks_words ~= false and vim.b[buf].snacks_words ~= false
          end,
        },
      },
      scroll = {
        enabled = true,
        config = {
          animate = {
            duration = { step = 15, total = 250 },
            easing = "linear",
          },
          -- faster animation when repeating scroll after delay
          animate_repeat = {
            delay = 100, -- delay in ms before using the repeat animation
            duration = { step = 5, total = 50 },
            easing = "linear",
          },
          -- what buffers to animate
          filter = function(buf)
            return vim.g.snacks_scroll ~= false
                and vim.b[buf].snacks_scroll ~= false
                and vim.bo[buf].buftype ~= "terminal"
          end,
        },
      },
      zen = {
        enabled = true,
        config = {
          width = 120,
          height = 30,
        },
      },
    },
  },

  -- NvimTree
  {
    "nvim-tree/nvim-tree.lua",
    init = function()
      -- Prevent buffer from having swapfile
      vim.api.nvim_create_autocmd("BufEnter", {
        pattern = "NvimTree_*",
        callback = function()
          vim.opt_local.swapfile = false
        end,
      })
    end,
  },

  -- Trouble
  {
    "folke/trouble.nvim",
    cmd = { "Trouble" },
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      -- Trouble v3 configuration
      auto_close = false,
      auto_open = false,
      auto_preview = true,
      auto_refresh = true,
      focus = true,
      keys = {
        ["?"] = "help",
        r = "refresh",
        R = "toggle_refresh",
        q = "close",
        o = "jump_close",
        ["<esc>"] = "cancel",
        ["<cr>"] = "jump",
        ["<2-leftmouse>"] = "jump",
        ["<c-s>"] = "jump_split",
        ["<c-v>"] = "jump_vsplit",
        ["}"] = "next",
        ["]]"] = "next",
        ["{"] = "prev",
        ["[["] = "prev",
        dd = "delete",
        d = { action = "delete", mode = "v" },
        i = "inspect",
        p = "preview",
        P = "toggle_preview",
        zo = "fold_open",
        zO = "fold_open_recursive",
        zc = "fold_close",
        zC = "fold_close_recursive",
        za = "fold_toggle",
        zA = "fold_toggle_recursive",
        zm = "fold_more",
        zM = "fold_close_all",
        zr = "fold_reduce",
        zR = "fold_open_all",
        zx = "fold_update",
        zX = "fold_update_all",
        zn = "fold_disable",
        zN = "fold_enable",
        zi = "fold_toggle_enable",
      },
    },
  },

  -- live preview
  {
    "brianhuster/live-preview.nvim",
    event = { "FileType html" },
    dependencies = {
      "nvim-telescope/telescope.nvim",
    },
    config = function()
      require("livepreview.config").set {
        port = 5500,
        browser = "default",
        dynamic_root = false,
        sync_scroll = true,
        picker = "telescope",
      }
    end,
  },
}
