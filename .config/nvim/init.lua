-- ~/.config/nvim/init.lua

-- SETTINGS
vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = "yes"
vim.o.termguicolors = false
vim.o.wrap = false
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.softtabstop = 2
vim.o.swapfile = false
vim.g.mapleader = " "
vim.o.winborder = "rounded"
vim.o.statusline = " %f %m %= %l:%c "
vim.o.clipboard = ""
vim.opt.mouse = "a"

-- STYLE OVERRIDES
vim.api.nvim_set_hl(0, "String", { ctermfg = 15 })
vim.api.nvim_set_hl(0, "StatusLine", { ctermfg = 15, ctermbg = "NONE", bold = true })
vim.api.nvim_set_hl(0, "StatusLineNC", { ctermfg = 8, ctermbg = "NONE" })
vim.api.nvim_set_hl(0, "PmenuSel", { cterm = { reverse = true } })
-- The selected row in mini.pick and oil. The default has only a truecolor
-- background, so with termguicolors off it was invisible.
vim.api.nvim_set_hl(0, "CursorLine", { cterm = { reverse = true } })
-- Diffs: the default DiffAdd/DiffText put color0 on color10/14, which are
-- both dark in this palette, so the text vanished. Reverse puts the terminal
-- background (light) on a dark ANSI color instead.
vim.api.nvim_set_hl(0, "DiffAdd", { ctermfg = 4, cterm = { reverse = true } })
vim.api.nvim_set_hl(0, "DiffDelete", { ctermfg = 1, cterm = { bold = true } })
vim.api.nvim_set_hl(0, "DiffChange", { cterm = { underline = true } })
vim.api.nvim_set_hl(0, "DiffText", { ctermfg = 0, ctermbg = 3, cterm = { bold = true } })

-- DECLARE PLUGINS
vim.pack.add({
	{ src = "https://github.com/echasnovski/mini.pick" },
	{ src = "https://github.com/stevearc/oil.nvim" },

	{ src = "https://github.com/nvim-treesitter/nvim-treesitter" },
	{ src = "https://github.com/neovim/nvim-lspconfig" },
	{ src = "https://github.com/mason-org/mason.nvim" },

	{ src = "https://github.com/hrsh7th/nvim-cmp"},
	{ src = "https://github.com/hrsh7th/cmp-nvim-lsp"},
	{ src = "https://github.com/hrsh7th/cmp-buffer"},
	{ src = "https://github.com/hrsh7th/cmp-path"},
	{ src = "https://github.com/supermaven-inc/supermaven-nvim"},
	{ src = "https://github.com/stevearc/conform.nvim" },
	{ src = "https://github.com/coder/claudecode.nvim" },
	{ src = "https://github.com/obsidian-nvim/obsidian.nvim", version = vim.version.range("*") },
})

-- LSP INIT
local capabilities = require("cmp_nvim_lsp").default_capabilities()
local enabled_servers = { "lua_ls", "rust_analyzer", "ts_ls", "html", "svelte" }

for _, server in ipairs(enabled_servers) do
  vim.lsp.config[server] = { capabilities = capabilities }
end

-- use external self compiled clangd
-- mason doesnt have a package for this platform
if vim.fn.executable("clangd") == 1 then
  vim.lsp.config.clangd = { capabilities = capabilities }
  table.insert(enabled_servers, "clangd")
end

vim.lsp.enable(enabled_servers)

-- CLANG FORMATTING
require("conform").setup({
  formatters_by_ft = {
    c = { "clang-format" },
    cpp = { "clang-format" },
  },
})

-- INIT PLUGINS
require "mini.pick".setup()
require "mason".setup()
-- Oil's own Ctrl-h (split) and Ctrl-l (refresh) would shadow pane switching.
require "oil".setup({
  keymaps = { ["<C-h>"] = false, ["<C-l>"] = false },
  win_options = { cursorline = true },
})

-- KEYMAPS
vim.keymap.set('n', '<leader>o', ':update<CR> :source<CR>')
vim.keymap.set('n', '<leader>f', ":Pick files<CR>")
vim.keymap.set('n', '<leader>h', ":Pick help<CR>")
vim.keymap.set('n', '<leader>g', ":Pick grep_live<CR>")
vim.keymap.set('n', '<leader>e', ":Oil<CR>")

-- Ctrl-h / Ctrl-l: pane left / right, from a terminal pane (Claude) too,
-- without Ctrl-\ Ctrl-n first. Esc still goes to the program in the terminal.
vim.keymap.set('n', '<C-h>', '<C-w>h')
vim.keymap.set('n', '<C-l>', '<C-w>l')
vim.keymap.set('x', '<C-h>', '<Esc><C-w>h')
vim.keymap.set('x', '<C-l>', '<Esc><C-w>l')
vim.keymap.set('t', '<C-h>', '<C-\\><C-n><C-w>h')
vim.keymap.set('t', '<C-l>', '<C-\\><C-n><C-w>l')
-- Back in a terminal pane, type straight away.
vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter" }, {
  pattern = "term://*",
  command = "startinsert",
})
vim.keymap.set("v", "<leader>y", '"+y')
vim.keymap.set("n", "<leader>0", ':set nonumber<CR> :set norelativenumber<CR> :lua vim.diagnostic.config({ signs = false })<CR>')

vim.keymap.set('n', '<leader>lf', function()
  require("conform").format({ lsp_fallback = true })
end)

-- CLAUDE CODE
-- Claude's proposed edits open here as diffs. Edit the right side, then
-- :w to accept, :q to reject.
-- Run claude in a split with <leader>ac, or from another terminal and type /ide.
require("claudecode").setup({
  -- nvim-settings.json makes this Claude ask before every edit (and before
  -- Bash commands that write files), so each change opens here as a diff.
  -- Claude started anywhere else edits without asking.
  terminal_cmd = "claude --settings ~/.claude/nvim-settings.json",
  terminal = { split_width_percentage = 0.40 },
  -- Each diff opens full screen in its own tab (original | proposed), with no
  -- Claude pane. Accepting or rejecting closes it and returns to Claude's tab.
  diff_opts = { open_in_new_tab = true, hide_terminal_in_new_tab = true },
})
-- Leave exactly 80 text columns (plus the number/sign gutter) on the left and
-- give Claude the rest. If that leaves Claude under 40, use the 0.40 above.
vim.keymap.set("n", "<leader>ac", function()
  local gutter = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1].textoff
  local width = vim.o.columns - 80 - gutter - 1 -- 1 = the split line
  local opts = {}
  if width >= 40 then
    -- The plugin takes a fraction and floors it; +0.5 keeps the width exact.
    opts.split_width_percentage = (width + 0.5) / vim.o.columns
  end
  require("claudecode.terminal").simple_toggle(opts)
end)

-- OBSIDIAN
-- Folders, names and templates match the vault's own .obsidian settings.
-- In a note, Enter follows the link or toggles the checkbox under the cursor.
require("obsidian").setup({
  legacy_commands = false,
  workspaces = {
    { name = "barrettjflowers", path = "~/Documents/Vault/barrettjflowers" },
  },
  notes_subdir = "bin",
  new_notes_location = "notes_subdir",
  -- Name the file after the title as typed; the default is a random ID.
  note_id_func = function(title)
    if title and title ~= "" then return title end
    return os.date("%Y-%m-%d %H%M%S")
  end,
  -- The default adds YAML frontmatter to every note on save.
  frontmatter = { enabled = false },
  templates = { folder = "templates", time_format = "hh:mma" },
  daily_notes = {
    folder = "daily-notes",
    date_format = "dddd, MMMM D YYYY",
    template = "{{date}}.md",
    default_tags = {},
    workdays_only = false,
  },
  -- create_new = false: Enter on a plain line does not turn it into a checkbox.
  checkbox = { order = { " ", "x" }, create_new = false },
  -- The "(create)" suggestion sorts above existing notes, and Enter takes the
  -- top item, so typing [[ would link to a new note by accident.
  completion = { create_new = false },
  picker = { name = "mini.pick" },
  -- Its colors need termguicolors, which is off here.
  ui = { enable = false },
})

-- SUPERMAVEN
require("supermaven-nvim").setup({
  disable_keymaps = true,
})


-- NVIM-CMP SETUP
local cmp = require("cmp")
local supermaven_preview = require("supermaven-nvim.completion_preview")
cmp.setup({
  snippet = {
    expand = function(args)
      vim.snippet.expand(args.body)
    end,
  },
  mapping = cmp.mapping.preset.insert({
    ["<Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_next_item()
      elseif supermaven_preview.has_suggestion() then
        supermaven_preview.on_accept_suggestion()
      else
        fallback()
      end
    end, { "i", "s" }),
    ["<S-Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_prev_item()
      else
        fallback()
      end
    end, { "i", "s" }),
    ["<CR>"] = cmp.mapping.confirm({ select = true }),
    ["<C-Space>"] = cmp.mapping.complete(),
  }),
  window = {
    completion = cmp.config.window.bordered({
      winhighlight = 'Normal:NormalFloat,FloatBorder:NormalFloat,CursorLine:PmenuSel,Search:None',
    }),
    documentation = cmp.config.window.bordered({
      winhighlight = 'FloatBorder:NormalFloat',
    }),
  },
  sources = cmp.config.sources({
    { name = "nvim_lsp" },
  }, {
    { name = "buffer" },
    { name = "path" },
  }),
})


