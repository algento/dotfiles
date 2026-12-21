-- ==========================================
-- Neovim 0.12 Native LSP Configuration
-- ==========================================

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("sejong-lsp-attach", { clear = true }),
  callback = function(event)
    local map = function(keys, func, desc, mode)
      mode = mode or "n"
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
    end

    -- Neovim 0.12 default LSP keymaps 비활성화 (기존 커스텀 단축키와의 혼선 방지)
    pcall(vim.keymap.del, "n", "gra", { buffer = event.buf })
    pcall(vim.keymap.del, "n", "grn", { buffer = event.buf })
    pcall(vim.keymap.del, "n", "grr", { buffer = event.buf })
    pcall(vim.keymap.del, "n", "gri", { buffer = event.buf })
    pcall(vim.keymap.del, "n", "grt", { buffer = event.buf })

    -- Navigation & Symbols
    map("gd", vim.lsp.buf.definition, "[G]oto [D]efinition")
    map("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
    map("<leader>D", require("fzf-lua").lsp_typedefs, "Type [D]efinition")
    map("<leader>ss", require("fzf-lua").lsp_document_symbols, "[S]earch document [S]ymbols")
    map("<leader>sS", require("fzf-lua").lsp_live_workspace_symbols, "[S]earch workspace [S]ymbols")
    map("gr", require("fzf-lua").lsp_references, "[G]oto [R]eferences")
    map("gI", require("fzf-lua").lsp_implementations, "[G]oto [I]mplementation")
    map("<leader>rn", vim.lsp.buf.rename, "[R]e[n]ame")
    map("<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction", { "n", "x" })

    -- Diagnostics
    map("<leader>sD", require("fzf-lua").diagnostics_document, "[S]how document [D]iagnostic")
    map("<leader>sd", require("fzf-lua").diagnostics_workspace, "[S]earch workspace [D]iagnostics")
    map("<leader>cd", vim.diagnostic.open_float, "Line [D]iagnostics (float)")
    map("[d", function()
      vim.diagnostic.jump({ count = -1, float = true })
    end, "Go to previous diagnostics")
    map("]d", function()
      vim.diagnostic.jump({ count = 1, float = true })
    end, "Go to next diagnostics")
    map("K", vim.lsp.buf.hover, "Show document under cursor")

    -- Document Highlight
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
      local highlight_augroup = vim.api.nvim_create_augroup("sejong-lsp-highlight", { clear = false })
      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.document_highlight,
      })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.clear_references,
      })
      vim.api.nvim_create_autocmd("LspDetach", {
        group = vim.api.nvim_create_augroup("sejong-lsp-detach", { clear = true }),
        callback = function(event2)
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds({ group = "sejong-lsp-highlight", buffer = event2.buf })
        end,
      })
    end

    -- 참조 간 이동: LazyVim(Spark)과 같은 키 (snacks.words 사용)
    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
      map("]]", function() Snacks.words.jump(vim.v.count1) end, "Next Reference")
      map("[[", function() Snacks.words.jump(-vim.v.count1) end, "Prev Reference")
      map("<A-n>", function() Snacks.words.jump(vim.v.count1, true) end, "Next Reference (cycle)")
      map("<A-p>", function() Snacks.words.jump(-vim.v.count1, true) end, "Prev Reference (cycle)")
    end

    -- Inlay Hints Toggle
    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
      map("<leader>th", function()
        vim.lsp.inlay_hint.enable(
          not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }),
          { bufnr = event.buf }
        )
      end, "[T]oggle Inlay [H]ints")
    end

    -- Ruff 전용 커맨드 & Hover 비활성화 (basedpyright에 위임)
    if client and client.name == "ruff" then
      vim.api.nvim_buf_create_user_command(event.buf, "RuffAutofix", function()
        vim.lsp.buf.code_action({
          context = { only = { "source.fixAll.ruff" } },
          apply = true,
        })
      end, { desc = "Ruff: Fix all auto-fixable problems" })

      vim.api.nvim_buf_create_user_command(event.buf, "RuffOrganizeImports", function()
        vim.lsp.buf.code_action({
          context = { only = { "source.organizeImports.ruff" } },
          apply = true,
        })
      end, { desc = "Ruff: Format imports" })

      client.server_capabilities.hoverProvider = false
    end

    -- Clangd 전용 키맵
    if client and client.name == "clangd" then
      map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch Source/Header")
    end

    -- Obsidian LSP 전용 완성 트리거 (blink.cmp 연동 및 [[ 입력 활성화용)
    if client and client.name == "obsidian-ls" then
      local chars = {}
      for i = 32, 126 do
        table.insert(chars, string.char(i))
      end
      client.server_capabilities.completionProvider.triggerCharacters = chars
      pcall(vim.lsp.completion.enable, true, client.id, event.buf, { autotrigger = true })
    end
  end,
})

-- Diagnostics UI
vim.diagnostic.config({
  severity_sort = true,
  underline = {
    severity = vim.diagnostic.severity.ERROR,
  },
  virtual_text = {
    source = "if_many",
    spacing = 2,
    prefix = "●",
  },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = " ",
      [vim.diagnostic.severity.WARN] = " ",
      [vim.diagnostic.severity.HINT] = " ",
      [vim.diagnostic.severity.INFO] = " ",
    },
  },
  float = {
    border = "rounded",
    source = "always",
  },
})

-- ==========================================
-- Native LSP Activation
-- nvim-lspconfig provides base lsp/*.lua definitions;
-- after/lsp/*.lua overrides are merged automatically by Neovim 0.12.
-- Note: rust_analyzer is managed by rustaceanvim (do not enable here).
-- ==========================================
local servers = {
  "lua_ls",
  "bashls",
  "basedpyright",
  "ruff",
  "clangd",
  "neocmake",
  "dockerls",
  "jsonls",
  "yamlls",
  "marksman",
  "html",
  "cssls",
  "copilot",
  "djlsp",
}

vim.lsp.enable(servers)
