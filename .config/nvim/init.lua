vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

local packer_compiled = vim.fn.stdpath('config') .. '/plugin/packer_compiled.lua'
if vim.fn.filereadable(packer_compiled) == 1 then
  vim.cmd('silent source ' .. packer_compiled)
end

require('plugins')

-- Load settings and keymaps
require('settings.options')
require('settings.keymaps')
