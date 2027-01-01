return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    lazy = false,
    config = function()
      local ts = require("nvim-treesitter")
      ts.setup({})

      local ensure_installed = {
        "bash",
        "c",
        "cmake",
        "comment",
        "cpp",
        "css",
        "csv",
        "cuda",
        "dockerfile",
        "doxygen",
        "git_config",
        "git_rebase",
        "gitcommit",
        "gitignore",
        "glsl",
        "go",
        "html",
        "htmldjango",
        "java",
        "javascript",
        "jinja",
        "jinja_inline",
        "json",
        "latex",
        "lua",
        "markdown",
        "markdown_inline",
        "ninja",
        "proto",
        "python",
        "query",
        "rust",
        "toml",
        "typescript",
        "vim",
        "vimdoc",
        "yaml",
      }

      -- 미설치 파서만 비동기 설치 (헤드리스 실행에서는 중단으로 인한 stale lock 방지를 위해 건너뜀)
      if #vim.api.nvim_list_uis() > 0 then
        local installed = {}
        for _, lang in ipairs(ts.get_installed()) do
          installed[lang] = true
        end
        local missing = {}
        for _, lang in ipairs(ensure_installed) do
          if not installed[lang] then
            table.insert(missing, lang)
          end
        end
        if #missing > 0 then
          ts.install(missing)
        end
      end

      -- zsh 파일은 bash 파서 사용
      vim.treesitter.language.register("bash", "zsh")

      -- Neovim 0.12 네이티브 Treesitter 하이라이트·들여쓰기 활성화 (폴딩은 nvim-ufo가 담당)
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("sejong-treesitter", { clear = true }),
        callback = function(args)
          local ft = vim.bo[args.buf].filetype
          if ft == "" or ft == "text" then
            return
          end
          if pcall(vim.treesitter.start, args.buf) then
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    init = function()
      vim.g.no_plugin_maps = true
    end,
    config = function()
      require("nvim-treesitter-textobjects").setup({
        select = {
          lookahead = true,
          include_surrounding_whitespace = true,
        },
        move = {
          set_jumps = true,
        },
      })

      local select = require("nvim-treesitter-textobjects.select")
      local swap = require("nvim-treesitter-textobjects.swap")
      local move = require("nvim-treesitter-textobjects.move")

      -- 함수·클래스·조건문·반복문·인자 오브젝트는 mini.ai(editting.lua)가 담당합니다(LazyVim과 같은 키).
      -- 여기에는 mini.ai에 없는 대입문 오브젝트만 둡니다.
      local select_maps = {
        ["a="] = { "@assignment.outer", "Select outer assignment" },
        ["i="] = { "@assignment.inner", "Select inner assignment" },
        ["l="] = { "@assignment.lhs", "Select assignment LHS" },
        ["r="] = { "@assignment.rhs", "Select assignment RHS" },
      }
      for lhs, spec in pairs(select_maps) do
        vim.keymap.set({ "x", "o" }, lhs, function()
          select.select_textobject(spec[1], "textobjects")
        end, { desc = spec[2] })
      end

      -- Swap
      vim.keymap.set("n", "<leader>na", function()
        swap.swap_next("@parameter.inner")
      end, { desc = "Swap next parameter" })
      vim.keymap.set("n", "<leader>nm", function()
        swap.swap_next("@function.outer")
      end, { desc = "Swap next function" })
      vim.keymap.set("n", "<leader>pa", function()
        swap.swap_previous("@parameter.inner")
      end, { desc = "Swap previous parameter" })
      vim.keymap.set("n", "<leader>pm", function()
        swap.swap_previous("@function.outer")
      end, { desc = "Swap previous function" })

      -- Move
      local move_next_start = {
        ["]f"] = { "@function.outer", "textobjects", "Next function start" },
        ["]a"] = { "@parameter.inner", "textobjects", "Next parameter start" },
        ["]c"] = { "@class.outer", "textobjects", "Next class start" },
        ["]i"] = { "@conditional.outer", "textobjects", "Next conditional start" },
        ["]l"] = { "@loop.outer", "textobjects", "Next loop start" },
        ["]s"] = { "@local.scope", "locals", "Next scope" },
        ["]z"] = { "@fold", "folds", "Next fold" },
      }
      for lhs, spec in pairs(move_next_start) do
        vim.keymap.set({ "n", "x", "o" }, lhs, function()
          move.goto_next_start(spec[1], spec[2])
        end, { desc = spec[3] })
      end

      local move_next_end = {
        ["]F"] = { "@function.outer", "Next function end" },
        ["]A"] = { "@parameter.inner", "Next parameter end" },
        ["]C"] = { "@class.outer", "Next class end" },
        ["]I"] = { "@conditional.outer", "Next conditional end" },
        ["]L"] = { "@loop.outer", "Next loop end" },
      }
      for lhs, spec in pairs(move_next_end) do
        vim.keymap.set({ "n", "x", "o" }, lhs, function()
          move.goto_next_end(spec[1], "textobjects")
        end, { desc = spec[2] })
      end

      local move_prev_start = {
        ["[f"] = { "@function.outer", "Prev function start" },
        ["[a"] = { "@parameter.inner", "Prev parameter start" },
        ["[c"] = { "@class.outer", "Prev class start" },
        ["[i"] = { "@conditional.outer", "Prev conditional start" },
        ["[l"] = { "@loop.outer", "Prev loop start" },
      }
      for lhs, spec in pairs(move_prev_start) do
        vim.keymap.set({ "n", "x", "o" }, lhs, function()
          move.goto_previous_start(spec[1], "textobjects")
        end, { desc = spec[2] })
      end

      local move_prev_end = {
        ["[F"] = { "@function.outer", "Prev function end" },
        ["[A"] = { "@parameter.inner", "Prev parameter end" },
        ["[C"] = { "@class.outer", "Prev class end" },
        ["[I"] = { "@conditional.outer", "Prev conditional end" },
        ["[L"] = { "@loop.outer", "Prev loop end" },
      }
      for lhs, spec in pairs(move_prev_end) do
        vim.keymap.set({ "n", "x", "o" }, lhs, function()
          move.goto_previous_end(spec[1], "textobjects")
        end, { desc = spec[2] })
      end
    end,
  },
}
