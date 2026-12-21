-- macOS와 같은 harpoon2 설정 (파일 북마크)
return {
  {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      local harpoon = require("harpoon")
      harpoon:setup()
      vim.keymap.set("n", "<leader>ha", function() harpoon:list():add() end, { desc = "[H]arpoon [A]dd" })
      vim.keymap.set("n", "<leader>hm", function() harpoon.ui:toggle_quick_menu(harpoon:list()) end, { desc = "[H]arpoon [M]enu" })
      for i = 1, 4 do
        vim.keymap.set("n", "<leader>h" .. i, function() harpoon:list():select(i) end, { desc = "[H]arpoon [" .. i .. "]" })
      end
    end,
  },
}
