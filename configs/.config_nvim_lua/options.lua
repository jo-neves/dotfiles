-- Core editor options. Required from init.lua before the plugins load.
--
-- Several of these exist so Neovim cooperates with coding agents that edit
-- files behind its back (Claude Code in a terminal split, etc.).

local opt = vim.opt

-- Pick up files changed on disk (by an agent, a formatter, git...).
opt.autoread = true
opt.updatetime = 250 -- also makes CursorHold fire quickly
opt.confirm = true   -- ask instead of failing on :q with unsaved changes

-- No swap files (they prompt when an agent edits an open file); undo survives restarts.
opt.swapfile = false
opt.undofile = true

-- Basics.
opt.number = true
opt.signcolumn = 'yes'
opt.expandtab = true
opt.shiftwidth = 4
opt.tabstop = 4
opt.splitright = true
opt.splitbelow = true
opt.ignorecase = true
opt.smartcase = true
opt.scrolloff = 8

-- `autoread` only applies when Neovim checks for changes, so check on the
-- events where an external edit is most likely to have happened. `checktime`
-- is skipped in the command-line window and while a terminal is in
-- Terminal-Job mode.
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'CursorHold', 'CursorHoldI', 'TermLeave' }, {
    group = vim.api.nvim_create_augroup('AutoReloadExternalChanges', { clear = true }),
    callback = function()
        if vim.fn.mode() ~= 'c' and vim.fn.getcmdwintype() == '' then
            vim.cmd('checktime')
        end
    end,
})

vim.api.nvim_create_autocmd('FileChangedShellPost', {
    group = vim.api.nvim_create_augroup('NotifyExternalChanges', { clear = true }),
    callback = function(args)
        vim.notify('Reloaded (changed on disk): ' .. vim.fn.fnamemodify(args.file, ':~:.'), vim.log.levels.INFO)
    end,
})
