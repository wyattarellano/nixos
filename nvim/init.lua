vim.opt.relativenumber = true
vim.opt.number = true

require("onedark").setup({ style = "dark" })
require("onedark").load()


-- Jump to end of line
vim.keymap.set("i", "<C-e>", "<End>", { desc = "End of line" })
