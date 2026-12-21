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
-- 프로젝트 루트(git 저장소 루트, 없으면 현재 디렉터리) 기준: LazyVim(Spark)의 <leader>ft와 같은 기준
vim.keymap.set("n", "<leader>ft", function()
  Snacks.terminal.toggle(nil, { cwd = Snacks.git.get_root() or vim.fn.getcwd() })
end, { desc = "Toggle Float Terminal (root)" })

-- 진단·알림 확인: LazyVim(Spark) 키와 같게 맞춤 (docs/apps/nvim.md 4절)
vim.keymap.set("n", "<leader>n", function() Snacks.notifier.show_history() end, { desc = "Notification History" })
vim.keymap.set("n", "<leader>un", function() Snacks.notifier.hide() end, { desc = "Dismiss All Notifications" })
vim.keymap.set("n", "<leader>cl", "<cmd>checkhealth vim.lsp<cr>", { desc = "LSP Info (checkhealth)" })
vim.keymap.set("n", "<leader>l", "<cmd>Lazy<cr>", { desc = "Lazy" })
vim.keymap.set("n", "<leader>xm", "<cmd>messages<cr>", { desc = "Messages" })
vim.keymap.set("n", "<leader>xg", function() vim.cmd.edit(vim.lsp.log.get_filename()) end, { desc = "LSP Log" })
