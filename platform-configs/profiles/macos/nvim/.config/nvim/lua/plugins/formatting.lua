return {
  {
    "stevearc/conform.nvim",
    event = { "BufReadPre", "BufNewFile" },
    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = false, timeout_ms = 1000, lsp_format = "fallback" })
        end,
        mode = { "n", "v" },
        desc = "[C]ode [F]ormat",
      },
    },
    opts = {
      notify_on_error = true,
      formatters_by_ft = {
        lua = { "stylua" },
        sh = { "shfmt" },
        bash = { "shfmt" },
        -- Web
        html = { "prettierd", "djlint" },
        htmldjango = { "djlint" },
        jinja = { "djlint" },
        javascript = { "prettierd" },
        typescript = { "prettierd" },
        css = { "prettierd" },
        -- Markup
        yaml = { "prettierd" },
        json = { "prettierd" },
        markdown = { "prettierd" },
        -- C / C++ / CMake
        c = { "clang-format" },
        cpp = { "clang-format" },
        cuda = { "clang-format" },
        cmake = { "cmake_format" },
        -- Python (Ruff 일원화: 자동 수정 → import 정리 → 포맷)
        python = { "ruff_fix", "ruff_organize_imports", "ruff_format" },
        -- Rust
        rust = { "rustfmt" },
      },
      formatters = {
        djlint = { prepend_args = { "--profile=jinja" } },
      },
      format_on_save = {
        async = false,
        timeout_ms = 1000,
        lsp_format = "fallback",
      },
    },
  },
}
