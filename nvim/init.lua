vim.wo.number = true -- Make line numbers default (default: false)
vim.o.relativenumber = true -- Set relative numbered lines (default: false)

vim.o.clipboard = "unnamedplus" -- Sync clipboard between OS and Neovim. (default: '')
  vim.o.wrap = false -- Display lines as one long line (default: true)
  vim.o.linebreak = true -- Companion to wrap, don't split words (default: false)
  vim.o.mouse = "a" -- Enable mouse mode (default: '')
  vim.o.autoindent = true -- Copy indent from current line when starting new one (default: true)
  vim.o.ignorecase = true -- Case-insensitive searching UNLESS \C or capital in search (default: false)
  vim.o.smartcase = true -- Smart case (default: false)
  vim.o.shiftwidth = 2 -- The number of spaces inserted for each indentation (default: 8)
  vim.o.tabstop = 2 -- Insert n spaces for a tab (default: 8)
  vim.o.softtabstop = 2 -- Number of spaces that a tab counts for while performing editing operations (default: 0)
  vim.o.expandtab = true -- Convert tabs to spaces (default: false)
  vim.o.scrolloff = 4 -- Minimal number of screen lines to keep above and below the cursor (default: 0)
vim.o.sidescrolloff = 8 -- Minimal number of screen columns either side of cursor if wrap is false (default: 0)
vim.o.splitbelow = true -- Force all horizontal splits to go below current window (default: false)
  vim.o.splitright = true -- Force all vertical splits to go to the right of current window (default: false)
vim.o.undofile = true
vim.o.completeopt = "menuone,noselect" -- Set completeopt to have a better completion experience (default: 'menu,preview')
  vim.opt.shortmess:append("c") -- Don't give |ins-completion-menu| messages (default: does not include 'c')
  vim.opt.iskeyword:append("-") -- Hyphenated words recognized by searches (default: does not include '-')
-- Don't continue comments automatically on Enter / o / O (runs per file, since filetype plugins reset it)
vim.api.nvim_create_autocmd("FileType", {
  callback = function()
    vim.opt_local.formatoptions:remove({ "c", "r", "o" })
  end,
})



-- Match the system Tokyo Night theme (hyprland.nix / kitty)
require("tokyonight").setup({ style = "night" })
vim.cmd.colorscheme("tokyonight-night")

-- Auto-close brackets and quotes
require("mini.pairs").setup()

-- Add/delete/replace surrounding brackets and quotes (sa, sd, sr)
require("mini.surround").setup()


-- Jump to end of line
vim.keymap.set("i", "<C-e>", "<End>", { desc = "End of line" })

-- Rename the symbol under the cursor everywhere (LSP)
vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, { desc = "LSP rename" })

-- LSP Servers
vim.lsp.enable({ "pyright", "nil_ls", "racket_langserver", "tsc", "html", "cssls" })

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    end
  end,
})

-- Show errors inline
vim.diagnostic.config({
  virtual_text = {
    prefix = "●", -- Could be '■', '▎', 'x'
    spacing = 4,
  },
})

-- Formatters (run on save)
require("conform").setup({
  formatters_by_ft = {
    python = { "ruff_format" },
    nix = { "nixfmt" },
    racket = { "raco_fmt" },
    javascript = { "prettierd" },
    html = { "prettierd" },
    css = { "prettierd" },
  },
  formatters = {
    raco_fmt = { command = "raco", args = { "fmt" }, stdin = true },
  },
  format_on_save = { timeout_ms = 1000, lsp_format = "fallback" },
})
