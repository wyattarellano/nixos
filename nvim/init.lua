vim.opt.relativenumber = true
vim.opt.number = true

require("onedark").setup({ style = "dark" })
require("onedark").load()


-- Jump to end of line
vim.keymap.set("i", "<C-e>", "<End>", { desc = "End of line" })

-- LSP Servers
vim.lsp.enable({ "pyright", "nil_ls", "racket_langserver" })

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    end
  end,
})

-- Show errors inline
vim.diagnostic.config({ virtual_text = true })

-- Formatters (run on save)
require("conform").setup({
  formatters_by_ft = {
    python = { "ruff_format" },
    nix = { "nixfmt" },
    racket = { "raco_fmt" },
  },
  formatters = {
    raco_fmt = { command = "raco", args = { "fmt" }, stdin = true },
  },
  format_on_save = { timeout_ms = 1000, lsp_format = "fallback" },
})
