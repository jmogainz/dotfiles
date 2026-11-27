-- =============================================================================
-- PostgreSQL — vim-dadbod + vim-dadbod-ui + vim-dadbod-completion
-- =============================================================================
-- Connections are NOT stored here. They are loaded from a private file outside
-- the repo: stdpath('data')/private/db_connections.lua  (see
-- lua/plugins/db_connections.example.lua for the format).
--
-- READ-ONLY is the DEFAULT — enforced via the PGOPTIONS environment variable
-- which psql inherits from Neovim as a child process. This is more reliable
-- than the libpq URI `options` query parameter, which dadbod re-encodes and
-- corrupts (it converts %20 → + when re-formatting URLs, which psql does not
-- decode as a space, causing "unrecognized configuration parameter" errors).
--
-- Keybindings (prefix <leader>q — "query", confirmed free in keymaps.lua):
--   <leader>qu — open/close DB UI sidebar
--   <leader>qw — toggle write mode (confirmation required to enable)
--   <leader>qf — find the DB buffer for the current file
--   <leader>qr — rename the current DB buffer
--   <leader>ql — show last query info
-- =============================================================================

local M = {}

-- ---------------------------------------------------------------------------
-- Connections — private file, one { name, url } per database. Each is offered
-- twice: read-only (default) and write (explicit toggle).
-- ---------------------------------------------------------------------------
local private = vim.fn.stdpath("data") .. "/private/db_connections.lua"
local ok, list = pcall(dofile, private)
if not ok or type(list) ~= "table" then
  list = {}
  vim.schedule(function()
    vim.notify("dadbod: no connections at " .. private, vim.log.levels.WARN)
  end)
end

local conns = { ro = {}, rw = {} }
for _, c in ipairs(list) do
  table.insert(conns.ro, { name = c.name .. " [RO]",   url = c.url })
  table.insert(conns.rw, { name = c.name .. " [RW ⚠]", url = c.url })
end

-- ---------------------------------------------------------------------------
-- State — explicitly initialised to false so lualine reads it on first render
-- ---------------------------------------------------------------------------
vim.g.db_write_mode = false

local function apply_mode()
  if vim.g.db_write_mode then
    vim.g.dbs = conns.rw
    -- Unset PGOPTIONS so psql child processes have no read-only GUC set
    vim.env.PGOPTIONS = nil
    vim.notify("⚠  DB WRITE MODE — mutations will execute against Postgres", vim.log.levels.WARN)
  else
    vim.g.dbs = conns.ro
    -- Set PGOPTIONS: psql inherits this and sends it to the server at connect time.
    -- The server enforces it at the protocol level — INSERT/UPDATE/DELETE/DDL are rejected.
    vim.env.PGOPTIONS = "-c default_transaction_read_only=on"
    vim.notify("🔒 DB READ-ONLY — default_transaction_read_only enforced at server", vim.log.levels.INFO)
  end
end

-- Toggle: confirmation required to enable writes, instant to disable
function M.toggle_write_mode()
  if vim.g.db_write_mode then
    vim.g.db_write_mode = false
    apply_mode()
  else
    vim.ui.select(
      { "Yes — enable write mode", "No — stay read-only" },
      { prompt = "⚠  Enable DB WRITE mode? INSERT/UPDATE/DELETE will execute!" },
      function(choice)
        if choice and choice:sub(1, 3) == "Yes" then
          vim.g.db_write_mode = true
          apply_mode()
        else
          vim.notify("Staying in read-only mode.", vim.log.levels.INFO)
        end
      end
    )
  end
end

-- ---------------------------------------------------------------------------
-- dadbod-ui settings
-- ---------------------------------------------------------------------------
vim.g.db_ui_save_location              = vim.fn.stdpath("data") .. "/db_queries"
-- Fixed temp location instead of random /tmp/nvim.* dirs — prevents NvimTree's
-- update_focused_file from ever navigating into system temp folders.
vim.g.db_ui_tmp_query_location         = vim.fn.expand("~/.cache/nvim/dadbod_tmp")
vim.g.db_ui_use_nerd_fonts             = 1
vim.g.db_ui_win_position               = "left"
vim.g.db_ui_winwidth                   = 40
-- Auto-execute when clicking a table/helper in the sidebar (List, Indexes, etc).
-- This is intentional UX — you clicked it, you want to see results, and the
-- results split + window sizing only opens when execution fires.
-- This is distinct from accidental execution (auto-save BufWritePost), which
-- is still fully disabled via execute_on_save = 0 below.
vim.g.db_ui_auto_execute_table_helpers = 1
vim.g.db_ui_show_help                  = 0
-- Disable execute-on-save: auto-save.nvim fires BufWritePost on InsertLeave/TextChanged.
vim.g.db_ui_execute_on_save            = 0

-- ---------------------------------------------------------------------------
-- Completion — dadbod-completion into nvim-cmp for SQL buffers only
-- ---------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
  pattern  = { "sql", "mysql", "plsql" },
  callback = function()
    local ok, cmp = pcall(require, "cmp")
    if not ok then return end
    cmp.setup.buffer({
      sources = cmp.config.sources({
        { name = "vim-dadbod-completion" },
        { name = "buffer" },
      }),
    })
  end,
  desc = "dadbod-completion: activate for SQL file types",
})

-- ---------------------------------------------------------------------------
-- Results window layout — force dbout (query results) to span the full bottom.
-- wincmd J moves the window to the very bottom of the editor and stretches it
-- to full width, regardless of whatever vertical splits (DBUI, etc.) are above.
-- ---------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
  pattern  = "dbout",
  callback = function()
    vim.cmd("wincmd J")
  end,
  desc = "dadbod: results window spans full bottom",
})

-- ---------------------------------------------------------------------------
-- <CR> to execute — buffer-local so Enter only means "run query" inside
-- dadbod SQL buffers. Everywhere else in Neovim, Enter is untouched.
-- <Plug> mappings are resolved at keypress time so ordering vs setup_buffer is fine.
-- ---------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
  pattern  = { "sql", "mysql", "plsql" },
  callback = function()
    vim.keymap.set("n", "<CR>", "<Plug>(DBUI_ExecuteQuery)",
      { buffer = true, silent = true, desc = "DB: execute query" })
    vim.keymap.set("v", "<CR>", "<Plug>(DBUI_ExecuteQuery)",
      { buffer = true, silent = true, desc = "DB: execute selection" })
  end,
  desc = "dadbod: <CR> executes query in SQL buffers",
})

-- ---------------------------------------------------------------------------
-- Keybindings — prefix <leader>q ("query")
-- Confirmed free: no <leader>q* mappings anywhere in keymaps.lua or plugin configs.
-- No standalone <leader>q mapping exists, so zero timeoutlen ambiguity.
-- ---------------------------------------------------------------------------
local function k(lhs, rhs, desc)
  vim.keymap.set("n", lhs, rhs, { silent = true, desc = desc })
end

k("<leader>qu", "<cmd>DBUIToggle<CR>",        "DB: toggle UI sidebar")
k("<leader>qf", "<cmd>DBUIFindBuffer<CR>",    "DB: find buffer")
k("<leader>qr", "<cmd>DBUIRenameBuffer<CR>",  "DB: rename buffer")
k("<leader>ql", "<cmd>DBUILastQueryInfo<CR>", "DB: last query info")
k("<leader>qw", M.toggle_write_mode,           "DB: toggle write mode (asks confirmation)")

-- ---------------------------------------------------------------------------
-- Boot into read-only mode immediately on load
-- ---------------------------------------------------------------------------
apply_mode()

return M
