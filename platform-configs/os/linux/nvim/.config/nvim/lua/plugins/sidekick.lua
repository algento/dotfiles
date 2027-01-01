-- macOS와 같은 Sidekick 설정: NES 끔, 터미널 멀티플렉서는 tmux. 키는 LazyVim ai.sidekick extra 기본을 따르고 <leader>ac만 추가
return {
  {
    "folke/sidekick.nvim",
    opts = {
      nes = { enabled = false },
      cli = { mux = { backend = "tmux", enabled = true } },
    },
    keys = {
      {
        "<leader>ac",
        function() require("sidekick.cli").toggle({ name = "claude", focus = true }) end,
        desc = "Sidekick Toggle Claude",
      },
    },
  },
}
