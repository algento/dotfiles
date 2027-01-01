-- macOS와 같은 Rust 전용 키 (LazyVim lang.rust extra의 rustaceanvim에 키만 추가)
-- LazyVim 기본 dr(Rust Debuggables)·cR(Code Action)은 그대로 둔다
return {
  {
    "mrcjkb/rustaceanvim",
    keys = {
      { "<leader>rb", function() Snacks.terminal.open("cargo build", { interactive = false }) end, ft = "rust", desc = "Rust Cargo Build" },
      { "<leader>rt", function() Snacks.terminal.open("cargo test", { interactive = false }) end, ft = "rust", desc = "Rust Cargo Test" },
      { "<leader>rr", "<cmd>RustLsp runnables<cr>", ft = "rust", desc = "Rust Runnables" },
      { "<leader>re", "<cmd>RustLsp expandMacro<cr>", ft = "rust", desc = "Rust Expand Macro" },
      { "<leader>rc", "<cmd>RustLsp openCargo<cr>", ft = "rust", desc = "Rust Open Cargo.toml" },
    },
  },
}
