return {
  -- ==========================================
  -- C / C++ / CMake
  -- ==========================================
  {
    "p00f/clangd_extensions.nvim",
    ft = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
    opts = {
      inlay_hints = { inline = false },
      ast = {
        role_icons = {
          type = "",
          declaration = "",
          expression = "",
          specifier = "",
          statement = "",
          ["template argument"] = "",
        },
      },
    },
    keys = {
      { "<leader>caS", "<cmd>ClangdAST<cr>", ft = { "c", "cpp", "cuda" }, desc = "Clangd AST" },
      { "<leader>cM", "<cmd>ClangdMemoryUsage<cr>", ft = { "c", "cpp", "cuda" }, desc = "Clangd Memory Usage" },
    },
  },
  {
    "Civitasv/cmake-tools.nvim",
    ft = { "cmake", "c", "cpp", "cuda" },
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = {
      cmake_generate_options = { "-DCMAKE_EXPORT_COMPILE_COMMANDS=1" },
      cmake_build_directory = "build/${variant:buildType}",
      cmake_soft_link_compile_commands = true,
    },
    keys = {
      { "<leader>cmg", "<cmd>CMakeGenerate<cr>", desc = "CMake Generate" },
      { "<leader>cmb", "<cmd>CMakeBuild<cr>", desc = "CMake Build" },
      { "<leader>cmr", "<cmd>CMakeRun<cr>", desc = "CMake Run" },
      { "<leader>cmd", "<cmd>CMakeDebug<cr>", desc = "CMake Debug" },
      { "<leader>cmt", "<cmd>CMakeSelectBuildTarget<cr>", desc = "CMake Select Target" },
    },
  },

  -- ==========================================
  -- Rust (rust-analyzer + codelldb + Cargo.toml)
  -- ==========================================
  {
    "mrcjkb/rustaceanvim",
    lazy = false, -- 자체 ftplugin으로 .rs 파일에서만 활성화됨
    init = function()
      vim.g.rustaceanvim = {
        server = {
          default_settings = {
            ["rust-analyzer"] = {
              cargo = {
                allFeatures = true,
                loadOutDirsFromCheck = true,
              },
              checkOnSave = true,
              check = {
                command = "clippy",
              },
              procMacro = {
                enable = true,
              },
            },
          },
        },
      }
    end,
    keys = {
      {
        "<leader>rb",
        function()
          Snacks.terminal.open("cargo build", { interactive = false })
        end,
        ft = "rust",
        desc = "Rust Cargo Build",
      },
      {
        "<leader>rt",
        function()
          Snacks.terminal.open("cargo test", { interactive = false })
        end,
        ft = "rust",
        desc = "Rust Cargo Test",
      },
      { "<leader>dr", "<cmd>RustLsp debuggables<cr>", ft = "rust", desc = "Rust Debuggables" },
      { "<leader>rr", "<cmd>RustLsp runnables<cr>", ft = "rust", desc = "Rust Runnables" },
      { "<leader>re", "<cmd>RustLsp expandMacro<cr>", ft = "rust", desc = "Rust Expand Macro" },
      { "<leader>rc", "<cmd>RustLsp openCargo<cr>", ft = "rust", desc = "Rust Open Cargo.toml" },
    },
  },
  {
    "saecki/crates.nvim",
    event = { "BufRead Cargo.toml" },
    opts = {
      completion = {
        crates = { enabled = true },
      },
      lsp = {
        enabled = true,
        actions = true,
        completion = true,
        hover = true,
      },
    },
  },

  -- ==========================================
  -- Python (uv / pyenv / conda venv 선택)
  -- ==========================================
  {
    "linux-cultist/venv-selector.nvim",
    ft = "python",
    cmd = "VenvSelect",
    dependencies = {
      "neovim/nvim-lspconfig",
      "ibhagwan/fzf-lua",
    },
    opts = {
      options = {
        picker = "fzf-lua",
      },
    },
    keys = {
      { "<leader>cv", "<cmd>VenvSelect<cr>", ft = "python", desc = "Select Python VirtualEnv" },
    },
  },
}
