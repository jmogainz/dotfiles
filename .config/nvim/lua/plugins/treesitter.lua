local ts = require('nvim-treesitter')
local textobjects = require('nvim-treesitter-textobjects')

ts.setup {}

textobjects.setup {
  select = {
    lookahead = true,
    selection_modes = {
      ['@parameter.outer'] = 'v',
      ['@function.outer'] = 'V',
    },
    include_surrounding_whitespace = false,
  },
  move = {
    set_jumps = true,
  },
}

local disabled = {
  cpp = true,
  dart = true,
}

local group = vim.api.nvim_create_augroup('UserTreesitterStart', { clear = true })

vim.api.nvim_create_autocmd('FileType', {
  group = group,
  callback = function(args)
    local ft = vim.bo[args.buf].filetype
    if disabled[ft] then
      return
    end

    local ok, installed = pcall(ts.get_installed, 'parsers')
    if not ok or not vim.list_contains(installed, ft) then
      return
    end

    pcall(vim.treesitter.start, args.buf, ft)
  end,
})

local select = require('nvim-treesitter-textobjects.select')
local move = require('nvim-treesitter-textobjects.move')

local function map_select(lhs, query)
  vim.keymap.set({ 'x', 'o' }, lhs, function()
    select.select_textobject(query, 'textobjects')
  end)
end

local function map_move(modes, lhs, fn, query)
  vim.keymap.set(modes, lhs, function()
    fn(query, 'textobjects')
  end)
end

map_select('af', '@function.outer')
map_select('if', '@function.inner')
map_select('ao', '@conditional.outer')
map_select('io', '@conditional.inner')
map_select('ac', '@class.outer')
map_select('ic', '@class.inner')
map_select('al', '@loop.outer')
map_select('il', '@loop.inner')
map_select('ab', '@block.outer')
map_select('ib', '@block.inner')
map_select('ap', '@parameter.outer')
map_select('ip', '@parameter.inner')
map_select('aC', '@comment.outer')
map_select('iC', '@comment.inner')

map_move({ 'n', 'x', 'o' }, ']f', move.goto_next_start, '@function.outer')
map_move({ 'n', 'x', 'o' }, ']F', move.goto_next_end, '@function.outer')
map_move({ 'n', 'x', 'o' }, '[f', move.goto_previous_start, '@function.outer')
map_move({ 'n', 'x', 'o' }, '[F', move.goto_previous_end, '@function.outer')
