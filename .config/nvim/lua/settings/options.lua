-- General settings
vim.o.mouse = 'a'
vim.o.number = true
vim.o.relativenumber = true
vim.o.clipboard = 'unnamedplus'
vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.expandtab = true
vim.o.autoindent = true
vim.o.incsearch = true
vim.o.hlsearch = true
vim.o.wrap = true
vim.o.cursorline = true
vim.o.timeoutlen = 300
vim.o.smartindent = false
vim.opt.maxsearchcount = 9999
vim.opt.fixeol = false
vim.opt.shada = "'1000,<50,:1000,s10,h"
vim.opt.grepprg   = "rg --vimgrep --smart-case --hidden --no-ignore"
vim.opt.grepformat = "%f:%l:%c:%m"   -- file:line:col:message (vimgrep format)

-- Qf settings
local fn      = vim.fn
local qf_file = fn.stdpath('state') .. '/last_qflist.lua'

local function save_qf()
  local qf = fn.getqflist()
  if vim.tbl_isempty(qf) then return end
  for _, it in ipairs(qf) do
    it.filename = fn.bufname(it.bufnr) -- keep path
    it.bufnr    = nil                  -- discard fragile id
  end
  fn.writefile(vim.tbl_map(vim.inspect, qf), qf_file)
end

local function load_qf()
  if fn.filereadable(qf_file) == 0 then return end
  local items = {}
  for _, l in ipairs(fn.readfile(qf_file)) do
    table.insert(items, assert(loadstring('return ' .. l))())
  end
  if #items > 0 then pcall(fn.setqflist, items, 'r') end
end

vim.api.nvim_create_autocmd('VimLeavePre', {callback = save_qf})
vim.api.nvim_create_autocmd('VimEnter',     {callback = load_qf})

-- Plantuml settings
vim.g['plantuml_previewer#plantuml_jar_path'] = '/opt/homebrew/Cellar/plantuml/1.2026.2/libexec/plantuml.jar'
vim.g['plantuml_previewer#java_path'] = '/opt/homebrew/opt/openjdk/bin/java'

-- LaTeX settings
vim.g.vimtex_view_method = 'skim'
vim.g.vimtex_compiler_method = 'latexmk'
vim.g.vimtex_view_general_viewer = 'skim'
vim.g.vimtex_view_automatic = 1
vim.g.vimtex_quickfix_mode = 0
vim.g.vimtex_lint_enabled = 0
vim.g.vimtex_check_enabled = 0

-- Suda settings
vim.g.suda_prompt = 'Password: '

-- Bookmarks settings
vim.g.bookmark_no_default_key_mappings = 1

-- FZF settings
-- ── helpers ---------------------------------------------------------------
-- Root cause of "Error running fzf ... key names required":
--   fzf.vim's s:wrap() filters g:fzf_action to STRING-typed values only before
--   calling fzf#wrap, which derives --expect= from the remaining keys.
--   A Lua closure (funcref) gets filtered out. If ALL actions are funcrefs,
--   the result is --expect= (empty value). fzf 0.73+ rejects this as fatal.
--
-- Fix: keep the Lua funcref for ctrl-q BUT also include the default
--   string-typed actions (ctrl-t/x/v). The filter keeps the strings so
--   --expect= is always non-empty. ctrl-q still works for sink-less commands
--   like :Files via fzf.vim's s:common_sink funcref dispatch.
local function files_to_qf(lines)
  local items = {}
  for _, p in ipairs(lines) do
    items[#items+1] = { filename = p, lnum = 1 }
  end
  vim.fn.setqflist({}, ' ', { title = 'fzf :Files', items = items })
  vim.cmd('copen')
end
vim.g.fzf_action = {
  ['ctrl-q'] = files_to_qf,   -- funcref: works for sink-less :Files via s:common_sink
  ['ctrl-t'] = 'tab split',   -- string: keeps --expect= non-empty for grep/sink* commands
  ['ctrl-x'] = 'split',
  ['ctrl-v'] = 'vsplit',
}
vim.g.fzf_layout = { window = { width = 1.00, height = 1.00 } }
vim.api.nvim_create_user_command('Rg', function(opts)
    local args = table.concat(opts.fargs, " ")
    -- Guard: rg requires a pattern; running without one exits with code 2,
    -- which fzf propagates as an error ("Error running ...").
    if args == "" then
        vim.notify("Rg requires a search pattern, e.g. :Rg foo", vim.log.levels.WARN)
        return
    end
    local command = 'rg --no-ignore --hidden --column --line-number --no-heading --color=always --glob "!.git/*" --glob "!.cache/*" --glob "!*.txt" --glob "!*.log" ' .. args
    vim.fn['fzf#vim#grep'](command, 1, vim.fn['fzf#vim#with_preview'](), opts.bang)
end, { bang = true, nargs = '*' })
vim.env.FZF_DEFAULT_COMMAND = 'rg --files -u --hidden --glob "!.git/*" --glob "!.cache/*"'
-- Both bind groups in one assignment — two consecutive assignments cause the first to be silently lost.
vim.env.FZF_DEFAULT_OPTS = '--bind=ctrl-j:down,ctrl-k:up --border=none --preview-window=border-none,wrap,hidden --bind=?:toggle-preview'

-- Colorscheme settings
vim.cmd('syntax enable')
vim.o.termguicolors = true
vim.o.background = 'dark'
vim.cmd('colorscheme dracula')

-- Enable persistent undo
vim.o.undofile = true
local target_path = vim.fn.stdpath('state') .. '/undo'
if not vim.fn.isdirectory(target_path) then
  vim.fn.mkdir(target_path, 'p', '0700')
end
vim.o.undodir = target_path

-- Copilot settings (copilot.vim removed; minuet owns completions now)
-- vim.g.copilot_enabled = 1
-- vim.g.copilot_no_tab_map = true
-- vim.g.copilot_assume_mapped = true

-- GitGutter settings
vim.g.gitgutter_enabled = 1

-- ALE settings
vim.g.ale_cpp_clang_options = '-Wall -Wextra -Wpedantic -Wconversion -Wsign-conversion --header-insertion=never'
vim.g.ale_cpp_gcc_options = '-std=c++17 -Wall -O2 -Wextra -Wpedantic -Wconversion -Wsign-conversion'
vim.g.ale_cpp_cc_options = '-Wall -Wextra -Wpedantic Wsign-conversion'
vim.g.ale_linters = {
    cpp = {'clang', 'g++'},
    c = {},
    python = {'ruff'},
    tex = {},
    lua = {},
    dart = {},
    go = {},
    sql = {},
}
vim.g.ale_verbose = 1
vim.g.ale_python_auto_virtualenv = 1  -- auto-detect .venv in project root
vim.g.ale_fixers = {
    python = {'ruff'},
}
vim.g.ale_fix_on_save = 1  -- auto-fix (sort imports, format) on :w

-- UndoTree settings
vim.g.undotree_SplitWidth = 60        -- Width of the undotree window
vim.g.undotree_SetFocusWhenToggle = 1 -- Focus the undotree window when toggled

-- Vim Illuminate
-- Change the highlight style
vim.api.nvim_set_hl(0, "IlluminatedWordText", { link = "Visual" })
vim.api.nvim_set_hl(0, "IlluminatedWordRead", { link = "Visual" })
vim.api.nvim_set_hl(0, "IlluminatedWordWrite", { link = "Visual" })

-- Auto-update highlight style on colorscheme change
vim.api.nvim_create_autocmd({ "ColorScheme" }, {
  pattern = { "*" },
  callback = function()
    vim.api.nvim_set_hl(0, "IlluminatedWordText", { link = "Visual" })
    vim.api.nvim_set_hl(0, "IlluminatedWordRead", { link = "Visual" })
    vim.api.nvim_set_hl(0, "IlluminatedWordWrite", { link = "Visual" })
  end
})

vim.cmd([[
  augroup AerialLineNumbers
    autocmd!
    autocmd FileType aerial setlocal number relativenumber
  augroup END
]])

local osc52_clipboard = require('vim.ui.clipboard.osc52')
local has_system_clipboard = vim.fn.executable('pbcopy') == 1 and vim.fn.executable('pbpaste') == 1
local osc52_max_raw_bytes = 96 * 1024 -- ~128 KiB once OSC52 base64-encodes the payload

local function clipboard_text(lines)
  return table.concat(lines, '\n')
end

local function copy_with_limit(reg)
  local osc52_copy = osc52_clipboard.copy(reg)

  return function(lines)
    if not has_system_clipboard then
      osc52_copy(lines)
      return
    end

    local text = clipboard_text(lines)
    if #text <= osc52_max_raw_bytes then
      osc52_copy(lines)
      return
    end

    vim.fn.system({ 'pbcopy' }, text)
    if vim.v.shell_error ~= 0 then
      vim.notify('pbcopy failed; falling back to OSC 52', vim.log.levels.WARN)
      osc52_copy(lines)
    end
  end
end

local function paste_with_limit(reg)
  if has_system_clipboard then
    return function()
      return vim.split(vim.fn.system({ 'pbpaste' }), '\n', { plain = true })
    end
  end

  return osc52_clipboard.paste(reg)
end

vim.g.clipboard = {
  name = 'OSC 52 with pbcopy fallback for large yanks',
  copy = {
    ['+'] = copy_with_limit('+'),
    ['*'] = copy_with_limit('*'),
  },
  paste = {
    ['+'] = paste_with_limit('+'),
    ['*'] = paste_with_limit('*'),
  },
}
