return {
  "catppuccin/nvim",
  name = "catppuccin",
  lazy = false,
  priority = 1000,
  opts = {
    flavour = "mocha",
    term_colors = true,
    transparent_background = true,
    integrations = {
      blink_cmp = true,
      dap = true,
      dap_ui = true,
      fzf = true,
      gitsigns = true,
      harpoon = true,
      mason = true,
      mini = { enabled = true },
      native_lsp = { enabled = true },
      render_markdown = true,
      snacks = true,
      treesitter = true,
      trouble = true,
      which_key = true,
    },
  },
  config = function(_, opts)
    require("catppuccin").setup(opts)
    vim.cmd.colorscheme("catppuccin-mocha")
    vim.api.nvim_set_hl(0, "Normal", { bg = "none" })
    vim.api.nvim_set_hl(0, "NormalFloat", { bg = "none" })
  end,
}
