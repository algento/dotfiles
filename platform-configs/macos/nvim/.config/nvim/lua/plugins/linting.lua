return {
  "mfussenegger/nvim-lint",
  event = {
    "BufReadPre",
    "BufNewFile",
  },
  opts = {
    -- Python(ruff+basedpyright)과 C/C++(clangd --clang-tidy)은 LSP가 실시간 진단하므로 중복 제외
    linters_by_ft = {
      dockerfile = { "hadolint" },
      cmake = { "cmakelint" },
      markdown = { "markdownlint-cli2" },
      text = { "vale" },
      html = { "djlint" },
      htmldjango = { "djlint" },
    },
  },
  config = function(_, opts)
    local lint = require("lint")
    lint.linters_by_ft = opts.linters_by_ft

    local lint_augroup = vim.api.nvim_create_augroup("sejong-lint", { clear = true })
    vim.api.nvim_create_autocmd({ "BufWritePost", "InsertLeave" }, {
      group = lint_augroup,
      callback = function()
        lint.try_lint()
      end,
    })

    vim.keymap.set("n", "<leader>cL", function()
      lint.try_lint()
    end, { desc = "Trigger linting for current file" })
  end,
}
