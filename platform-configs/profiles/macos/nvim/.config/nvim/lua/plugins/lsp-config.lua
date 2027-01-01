return {
  -- Neovim 0.12 native vim.lsp.config()용 서버 정의 사전 (cmd, filetypes, root_markers)
  {
    "neovim/nvim-lspconfig",
    lazy = false,
  },
  -- JSON/YAML 스키마 카탈로그 (after/lsp/jsonls.lua, yamlls.lua에서 사용)
  {
    "b0o/SchemaStore.nvim",
    lazy = true,
  },
  {
    "mason-org/mason.nvim",
    opts = {
      ui = {
        icons = {
          package_installed = "✓",
          package_pending = "➜",
          package_uninstalled = "✗",
        },
      },
    },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    opts = {
      ensure_installed = {
        -- LSP Servers
        "lua-language-server",
        "bash-language-server",
        "basedpyright",
        "ruff",
        "neocmakelsp",
        "dockerfile-language-server",
        "json-lsp",
        "yaml-language-server",
        "html-lsp",
        "css-lsp",
        "django-template-lsp",
        "copilot-language-server",
        "marksman",

        -- Formatters / Linters / Debuggers
        "stylua",
        "shfmt",
        "debugpy",
        "clang-format",
        "codelldb",
        "cmakelang",
        "cmakelint",
        "markdownlint-cli2",
        "markdown-toc",
        "djlint",
        "prettierd",
        "hadolint",
      },
    },
  },
  -- Neovim Lua API 자동완성
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {},
  },
}
