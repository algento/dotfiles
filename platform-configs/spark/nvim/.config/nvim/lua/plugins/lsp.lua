-- Mason에는 arm64용 clangd가 없어 설치에 실패하고 서버가 켜지지 않는다.
-- brew llvm(Brewfile.spark)의 clangd를 쓰도록 Mason 설치를 건너뛰고 직접 활성화한다
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        clangd = { mason = false },
      },
    },
  },
}
