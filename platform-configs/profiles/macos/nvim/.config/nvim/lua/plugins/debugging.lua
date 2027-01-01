return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      { "theHamsta/nvim-dap-virtual-text", opts = {} },
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")
      dapui.setup()

      dap.listeners.before.attach.dapui_config = function()
        dapui.open()
      end
      dap.listeners.before.launch.dapui_config = function()
        dapui.open()
      end
      dap.listeners.before.event_initialized.dapui_config = function()
        dapui.open()
      end
      dap.listeners.before.event_terminated.dapui_config = function()
        dapui.close()
      end
      dap.listeners.before.event_exited.dapui_config = function()
        dapui.close()
      end

      -- C/C++/Rust codelldb 어댑터
      dap.adapters.codelldb = {
        type = "server",
        port = "${port}",
        executable = {
          command = vim.fn.expand("$HOME/.local/share/nvim/mason/bin/codelldb"),
          args = { "--port", "${port}" },
        },
      }
      dap.configurations.cpp = {
        {
          name = "Launch file",
          type = "codelldb",
          request = "launch",
          program = function()
            return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
          end,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
        },
      }
      dap.configurations.c = dap.configurations.cpp
      dap.configurations.rust = dap.configurations.cpp

      vim.keymap.set("n", "<leader>db", dap.toggle_breakpoint, { desc = "DAP: Toggle Breakpoint" })
      vim.keymap.set("n", "<leader>dc", dap.continue, { desc = "DAP: Continue" })
      vim.keymap.set("n", "<leader>di", dap.step_into, { desc = "DAP: Step Into" })
      vim.keymap.set("n", "<leader>do", dap.step_over, { desc = "DAP: Step Over" })
      vim.keymap.set("n", "<leader>dt", dap.step_out, { desc = "DAP: Step Out" })
      vim.keymap.set("n", "<leader>du", dapui.toggle, { desc = "DAP: Toggle UI" })

      -- LazyVim(Spark) dap.core와 같은 나머지 키. do/dt는 macOS 방식(Step Over/Out)을 Spark도 따름
      local map = vim.keymap.set
      map("n", "<leader>dO", dap.step_over, { desc = "DAP: Step Over" })
      map("n", "<leader>dT", dap.terminate, { desc = "DAP: Terminate" })
      map("n", "<leader>dB", function()
        dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
      end, { desc = "DAP: Breakpoint Condition" })
      map("n", "<leader>dC", dap.run_to_cursor, { desc = "DAP: Run to Cursor" })
      map("n", "<leader>dl", dap.run_last, { desc = "DAP: Run Last" })
      map("n", "<leader>dP", dap.pause, { desc = "DAP: Pause" })
      map("n", "<leader>dg", dap.goto_, { desc = "DAP: Go to Line (No Execute)" })
      map("n", "<leader>dj", dap.down, { desc = "DAP: Down" })
      map("n", "<leader>dk", dap.up, { desc = "DAP: Up" })
      map("n", "<leader>ds", dap.session, { desc = "DAP: Session" })
      map("n", "<leader>dr", dap.repl.toggle, { desc = "DAP: Toggle REPL" })
      map("n", "<leader>da", function()
        local args = vim.split(vim.fn.input("Run with Args: "), " ", { trimempty = true })
        dap.continue({ before = function(config)
          config.args = args
          return config
        end })
      end, { desc = "DAP: Run with Args" })
      map({ "n", "x" }, "<leader>de", function() dapui.eval() end, { desc = "DAP: Eval" })
      map("n", "<leader>dw", function() require("dap.ui.widgets").hover() end, { desc = "DAP: Widgets" })
    end,
  },
  {
    "mfussenegger/nvim-dap-python",
    ft = "python",
    dependencies = {
      "mfussenegger/nvim-dap",
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
    },
    config = function()
      local path = vim.fn.expand("~/.local/share/nvim/mason/packages/debugpy/venv/bin/python")
      local dap_python = require("dap-python")
      dap_python.setup(path)
      -- LazyVim(Spark) lang.python extra와 같은 키 (이전: <leader>dpr)
      vim.keymap.set("n", "<leader>dPt", dap_python.test_method, { desc = "Debug Method" })
      vim.keymap.set("n", "<leader>dPc", dap_python.test_class, { desc = "Debug Class" })
    end,
  },
}
