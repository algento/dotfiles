-- lang.markdown extra 조정: 렌더러(render-markdown) 설정은 macOS와 같게 맞춥니다.
-- macOS는 extra 없이 lazy.nvim을 직접 구성하므로 플러그인 기본값 + 아래 옵션입니다.
-- extra가 바꾸는 값(checkbox·sign·code.width)은 플러그인 기본값으로 되돌립니다.
-- 린트 규칙은 ~/.markdownlint-cli2.yaml에서 완화합니다. markdownlint-cli2는 작업 폴더 위쪽에서만
-- 설정을 찾으므로 홈의 전역 설정은 --config로 직접 넘깁니다.
local lint_config = vim.fn.expand("~/.markdownlint-cli2.yaml")

return {
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = {
      linters = {
        ["markdownlint-cli2"] = { args = { "--config", lint_config, "-" } },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters = {
        ["markdownlint-cli2"] = { prepend_args = { "--config", lint_config } },
      },
    },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.icons" },
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    opts = {
      debounce = 150,
      file_types = { "markdown", "quarto", "rmd" },
      checkbox = { enabled = true },
      heading = {
        enabled = true,
        sign = true,
        icons = { "󰎤 ", "󰎧 ", "󰎪 ", "󰎭 ", "󰎱 ", "󰎳 " },
        border = true,
        border_virtual = true,
      },
      code = {
        enabled = true,
        sign = true,
        width = "full",
        style = "full", -- "full" = 테두리 + 배경 / "minimal" = 단순 박스
        language_border = " ",
        language_left = "",
        language_right = "",
        left_pad = 2,
        right_pad = 4,
        highlight = "CursorLine",
      },
      latex = { enabled = false },
      html = {
        enabled = true,
        comment = { conceal = false },
      },
    },
  },
}
