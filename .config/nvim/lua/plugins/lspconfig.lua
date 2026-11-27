-- Capabilities
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities = require('cmp_nvim_lsp').default_capabilities(capabilities)
capabilities.offsetEncoding = { "utf-16" }

-- Shared on_attach function
local on_attach = function(client, bufnr)
  local function buf_set_keymap(...)
    vim.api.nvim_buf_set_keymap(bufnr, ...)
  end

  local opts = { noremap = true, silent = true }

  -- Existing Language Server Protocol (LSP) mappings
  buf_set_keymap('n', 'gd', '<Cmd>lua vim.lsp.buf.definition()<CR>', opts)
  buf_set_keymap('n', 'gD', '<Cmd>lua vim.lsp.buf.declaration()<CR>', opts)
  buf_set_keymap('n', 'gi', '<Cmd>lua vim.lsp.buf.implementation()<CR>', opts)
  buf_set_keymap('n', 'gr', '<Cmd>lua vim.lsp.buf.references()<CR>', opts)
  buf_set_keymap('n', 'gs', '<Cmd>ClangdSwitchSourceHeader<CR>', opts)
  buf_set_keymap('n', 'gA', '<Cmd>lua vim.lsp.buf.code_action()<CR>', opts)
  buf_set_keymap('n', 'K', '<Cmd>lua vim.lsp.buf.hover()<CR>', opts)
  buf_set_keymap('n', '<Leader>rn', '<Cmd>lua vim.lsp.buf.rename()<CR>', opts)
  buf_set_keymap('n', '<Leader>f', '<Cmd>lua vim.lsp.buf.format({ async = true })<CR>', opts)
end

-- Clangd
vim.lsp.config('clangd', {
  cmd = {
    "clangd",
    "--header-insertion=never",
    "--completion-style=detailed",
    "--cross-file-rename",
    "--clang-tidy",
  },
  filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
  capabilities = capabilities,
  on_attach = on_attach,
})

-- Python LSP (pylsp) with mypy
vim.lsp.config('pylsp', {
  capabilities = capabilities,
  on_attach = on_attach,
  settings = {
    pylsp = {
      plugins = {
        -- Disable default style checkers (ruff handles this)
        pyflakes    = { enabled = false },
        pycodestyle = { enabled = false },
        mccabe      = { enabled = false },
        autopep8    = { enabled = false },
        yapf        = { enabled = false },
        -- Disable rope (slow, not needed)
        rope_autoimport = { enabled = false },
        rope_completion = { enabled = false },
        -- mypy: uses the project's pyproject.toml config
        pylsp_mypy = {
          enabled = true,
          live_mode = false,   -- check on save, not every keystroke
          dmypy = false,
          report_progress = true,
        },
      },
    },
  },
})

-- Lua language server
vim.lsp.config('lua_ls', {
  capabilities = capabilities,
  on_attach = on_attach,
  settings = {
    Lua = {
      runtime = {
        version = 'LuaJIT',
      },
      diagnostics = {
        globals = { 'vim' },
      },
      workspace = {
        library = vim.api.nvim_get_runtime_file("", true),
        checkThirdParty = false,
      },
      telemetry = {
        enable = false,
      },
    },
  },
})

-- Dart language server
vim.lsp.config('dartls', {
  capabilities = capabilities,
  on_attach = on_attach,
})

-- Go language server
vim.lsp.config('gopls', {
  capabilities = capabilities,
  on_attach = on_attach,
  settings = {
    gopls = {
      buildFlags = { "-tags=dev_test,dev,integration,unit" },
    },
  },
})

-- Rust Analyzer
vim.lsp.config('rust_analyzer', {
  capabilities = capabilities,
  on_attach = on_attach,
  settings = {
    ["rust-analyzer"] = {
      cargo = {
        allFeatures = true,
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
})

vim.lsp.config('omnisharp', {
  cmd = { "omnisharp-mono", "--languageserver", "--hostPID", tostring(vim.fn.getpid()) },
  -- Unity projects often benefit from this:
  capabilities = capabilities,
  on_attach = on_attach,
  enable_editorconfig_support = true,
  enable_roslyn_analyzers = true,
  organize_imports_on_format = true,
})

-- Enable all of the above Language Server Protocol (LSP) configs
vim.lsp.enable({ 'clangd', 'pylsp', 'lua_ls', 'dartls', 'gopls', 'rust_analyzer', 'omnisharp' })
