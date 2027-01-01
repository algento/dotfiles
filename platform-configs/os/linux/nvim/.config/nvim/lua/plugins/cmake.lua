-- macOS와 같은 CMake·Clangd 키 (<leader>cm* 접두사)
-- LazyVim의 <leader>cm(Mason)은 그대로 있으며, 단독으로 누르면 cm* 키 때문에 timeout 후 열린다
return {
  {
    "Civitasv/cmake-tools.nvim",
    keys = {
      { "<leader>cmg", "<cmd>CMakeGenerate<cr>", desc = "CMake Generate" },
      { "<leader>cmb", "<cmd>CMakeBuild<cr>", desc = "CMake Build" },
      { "<leader>cmr", "<cmd>CMakeRun<cr>", desc = "CMake Run" },
      { "<leader>cmd", "<cmd>CMakeDebug<cr>", desc = "CMake Debug" },
      { "<leader>cmt", "<cmd>CMakeSelectBuildTarget<cr>", desc = "CMake Select Target" },
    },
  },
  {
    "p00f/clangd_extensions.nvim",
    keys = {
      { "<leader>caS", "<cmd>ClangdAST<cr>", ft = { "c", "cpp", "cuda" }, desc = "Clangd AST" },
    },
  },
}
