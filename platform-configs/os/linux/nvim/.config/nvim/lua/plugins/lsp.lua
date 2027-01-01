-- arm64(DGX Spark 등)에서는 Mason clangd가 없어 brew llvm의 clangd를 사용한다.
-- PATH에 clangd가 이미 있으면 시스템/brew clangd를 쓰고, 없을 때만 Mason에 위임한다.
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        clangd = { mason = vim.fn.executable("clangd") ~= 1 },
      },
    },
  },
}
