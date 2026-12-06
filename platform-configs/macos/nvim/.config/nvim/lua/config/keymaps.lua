-- <leader>:Space setting
vim.keymap.set({ "n", "v" }, "<Space>", "<Nop>", { silent = true })
vim.keymap.set("i", "<Space>", "<Space>", { noremap = true, silent = true })

--# Search, Copy and Save ---------------------------------------#
vim.keymap.set("n", "<leader>h", ":nohlsearch<CR>", { silent = true, desc = "Clear search highlight" })
vim.keymap.set("v", "<leader>y", '"*y', { desc = "Yank to system clipboard" })
vim.keymap.set("n", "<D-s>", "<Esc>:w<CR>", { silent = true, desc = "Save file" })

--# Diagnostics ---------------------------------------#
vim.keymap.set("n", "<leader>df", function()
  vim.diagnostic.open_float()
end, { desc = "Open [D]iagnostics in [F]loat" })

--# Snacks.nvim Terminal ---------------------------------------#
vim.keymap.set("n", "<leader>ft", function()
  Snacks.terminal.toggle()
end, { desc = "Toggle Float Terminal" })
