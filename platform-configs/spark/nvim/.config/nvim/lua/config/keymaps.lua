-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- macOS 설정과 같은 키를 추가합니다. LazyVim 기본 키는 바꾸지 않고, 비어 있는 키만 씁니다.
-- 퍼지 검색·탐색은 LazyVim 기본인 snacks.nvim으로 유지하므로 기능이 같은 Snacks 함수에 매핑합니다.
local map = vim.keymap.set

-- 일반
map("n", "<leader>h", "<cmd>nohlsearch<cr>", { silent = true, desc = "Clear search highlight" })
map("v", "<leader>y", '"*y', { desc = "Yank to system clipboard" })

-- 진단 (LazyVim은 <leader>cd, macOS는 <leader>df: 둘 다 사용)
map("n", "<leader>df", vim.diagnostic.open_float, { desc = "Line Diagnostics (float)" })

-- 도구
map("n", "<leader>lg", function() Snacks.lazygit() end, { desc = "Lazygit" })
map("n", "<C-n>", function() Snacks.explorer() end, { desc = "Explorer (Snacks)" })

-- 검색: macOS를 LazyVim의 f(여는 것)/s(찾는 것) 규칙에 맞췄으므로 LazyVim 기본 키를 그대로 씁니다.
-- 예외) <leader>/ 는 macOS처럼 현재 버퍼 검색(LazyVim 기본은 프로젝트 grep: <leader>sg로 이동 없이 사용 가능)
map("n", "<leader>/", function() Snacks.picker.lines() end, { desc = "Buffer Lines (macOS)" })
-- WORD 검색은 LazyVim에 대응 키가 없어 macOS와 같은 <leader>sx(extended word)로 추가
map("n", "<leader>sx", function() Snacks.picker.grep({ search = vim.fn.expand("<cWORD>") }) end, { desc = "Grep WORD under Cursor (extended word)" })

-- LSP (LazyVim 기본 키와 같은 기능의 macOS 키)
map("n", "<leader>rn", vim.lsp.buf.rename, { desc = "Rename Symbol" })
map("n", "<leader>D", function() Snacks.picker.lsp_type_definitions() end, { desc = "Type Definition" })
Snacks.toggle.inlay_hints():map("<leader>th")

-- 디버거: macOS와 같이 do = Step Over, dt = Step Out. LazyVim의 Terminate(dt)는 dT로 옮겨 기능을 유지한다
-- (LazyVim 원래 Step Out `do`와 Step Over `dO`는 dt와 do로 흡수되어 같은 기능이 남는다)
map("n", "<leader>do", function() require("dap").step_over() end, { desc = "Step Over" })
map("n", "<leader>dt", function() require("dap").step_out() end, { desc = "Step Out" })
map("n", "<leader>dT", function() require("dap").terminate() end, { desc = "Terminate" })

-- 수동 린트: macOS와 같은 <leader>cL (LazyVim에는 대응 키 없음, <leader>l은 Lazy)
map("n", "<leader>cL", function() require("lint").try_lint() end, { desc = "Lint current file" })

-- 진단·알림 확인: <leader>n 알림 기록, un 알림 닫기, cl LSP Info, l Lazy는 LazyVim 기본. 없는 것만 macOS와 같게 추가
map("n", "<leader>xm", "<cmd>messages<cr>", { desc = "Messages" })
map("n", "<leader>xg", function() vim.cmd.edit(vim.lsp.log.get_filename()) end, { desc = "LSP Log" })
