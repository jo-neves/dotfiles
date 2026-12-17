-- Loads only what the specs need, so they don't run the whole config.
local config_root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h')
local lazy_root = vim.fn.stdpath('data') .. '/lazy/'

vim.opt.runtimepath:prepend(config_root)
for _, plugin in ipairs({
    'plenary.nvim', 'which-key.nvim', 'toggleterm.nvim', 'neo-tree.nvim', 'nui.nvim', 'nvim-web-devicons',
}) do
    vim.opt.runtimepath:prepend(lazy_root .. plugin)
end

vim.opt.swapfile = false
vim.g.mapleader = ' '

vim.cmd('runtime plugin/plenary.vim')
require('helpers')
