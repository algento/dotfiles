return {
  "ibhagwan/fzf-lua",
  -- dependencies = { "nvim-tree/nvim-web-devicons" },
  dependencies = { "nvim-mini/mini.icons" },
  opts = {
    winopts = {
      preview = {
        layout = "vertical",
      },
    },
    files = {
      fd_opts = [[--color=never --hidden --follow --type f --exclude .git --exclude .obsidian --exclude Attachments]],
    },
    grep = {
      rg_opts = [[--color=never --hidden --follow --line-number --column --smart-case -g '!.git' -g '!.obsidian/**' -g '!**/Attachments/**']],
    },
    keymap = {
      fzf = {
        ["ctrl-q"] = "select-all+accept",
      },
    },
  },
  keys = {
    {
      "<leader>ff",
      function()
        require("fzf-lua").files()
      end,
      desc = "[F]ind [F]iles in project directory",
    },
    {
      "<leader>sg",
      function()
        require("fzf-lua").live_grep()
      end,
      desc = "[S]earch by [G]repping in project directory",
    },
    -- for convenient check of neovim configuration
    {
      "<leader>fc",
      function()
        require("fzf-lua").files({ cwd = vim.fn.stdpath("config") })
      end,
      desc = "[F]ind in neovim [C]onfiguration",
    },
    -- for easily checking neovim help functions
    {
      "<leader>sh",
      function()
        require("fzf-lua").helptags()
      end,
      desc = "[S]earch [H]elp",
    },
    {
      "<leader>sk",
      function()
        require("fzf-lua").keymaps()
      end,
      desc = "[S]earch [K]eymaps",
    },
    -- for using fzf-lua's useful builtin function with ui
    {
      "<leader>fz",
      function()
        require("fzf-lua").builtin()
      end,
      desc = "[F]ind builtin F[Z]F",
    },
    {
      "<leader>fb",
      function()
        require("fzf-lua").buffers()
      end,
      desc = "[F]ind [B]uffers",
    },
    {
      "<leader>,",
      function()
        require("fzf-lua").buffers()
      end,
      desc = "Find existing buffers",
    },
    {
      "<leader>sw",
      function()
        require("fzf-lua").grep_cword()
      end,
      desc = "[S]earch current [W]ord",
    },
    -- WORD 검색은 LazyVim에 대응 키가 없어 macOS·Spark 모두 <leader>sx(extended word)로 둠
    {
      "<leader>sx",
      function()
        require("fzf-lua").grep_cWORD()
      end,
      desc = "[S]earch current WORD (e[x]tended word)",
    },
    {
      "<leader>sR",
      function()
        require("fzf-lua").resume()
      end,
      desc = "[S]earch [R]esume",
    },
    {
      "<leader>fl",
      function()
        require("fzf-lua").grep({
          prompt = "Find+Replace > ",
          actions = {
            ["ctrl-q"] = function(selected)
              vim.cmd("copen")
              print("→ Send to Quickfix. do `:cfdo %s/old/new/ge | update`")
            end,
          },
        })
      end,
      desc = "[F]ind replace [L]ist",
    },
    {
      "<leader>fr",
      function()
        require("fzf-lua").oldfiles()
      end,
      desc = "[F]ind [R]ecent files",
    },
    -- LazyVim과 같게 <leader><leader>는 파일 찾기(<leader>ff와 동일). 버퍼 전환은 <leader>, 또는 <leader>fb
    {
      "<leader><leader>",
      function()
        require("fzf-lua").files()
      end,
      desc = "Find files in project directory",
    },
    {
      "<leader>/",
      function()
        require("fzf-lua").lgrep_curbuf()
      end,
      desc = "[/] Live grep the current buffer",
    },
  },
}
