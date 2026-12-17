function SetupGlobalAgentKeymaps()
    RegisterWhichKeyGroup('tc', 'Agent (Claude Code)')

    Keymap('n', '<leader>tcc', '<cmd>ClaudeCode<CR>', DefaultKeymapOpts('Toggle Claude Code'))
    Keymap('n', '<leader>tcf', '<cmd>ClaudeCodeFocus<CR>', DefaultKeymapOpts('Focus Claude Code'))
    Keymap('n', '<leader>tcr', '<cmd>ClaudeCode --resume<CR>', DefaultKeymapOpts('Resume a conversation'))
    Keymap('n', '<leader>tcC', '<cmd>ClaudeCode --continue<CR>', DefaultKeymapOpts('Continue last conversation'))
    Keymap('n', '<leader>tcm', '<cmd>ClaudeCodeSelectModel<CR>', DefaultKeymapOpts('Select model'))
    Keymap('n', '<leader>tcb', '<cmd>ClaudeCodeAdd %<CR>', DefaultKeymapOpts('Add current buffer'))
    Keymap('v', '<leader>tcs', '<cmd>ClaudeCodeSend<CR>', DefaultKeymapOpts('Send selection'))
    Keymap('n', '<leader>tcy', '<cmd>ClaudeCodeDiffAccept<CR>', DefaultKeymapOpts('Accept diff'))
    Keymap('n', '<leader>tcn', '<cmd>ClaudeCodeDiffDeny<CR>', DefaultKeymapOpts('Deny diff'))

    -- Terminal ergonomics: <C-\><C-n> leaves Terminal-Job mode (Esc is left
    -- alone because Claude Code uses it), Alt+hjkl moves between windows.
    vim.api.nvim_create_autocmd('TermOpen', {
        group = vim.api.nvim_create_augroup('AgentTerminalKeymaps', { clear = true }),
        callback = function(args)
            local o = { buffer = args.buf, silent = true, noremap = true }
            Keymap('t', '<A-h>', '<C-\\><C-n><C-w>h', o)
            Keymap('t', '<A-j>', '<C-\\><C-n><C-w>j', o)
            Keymap('t', '<A-k>', '<C-\\><C-n><C-w>k', o)
            Keymap('t', '<A-l>', '<C-\\><C-n><C-w>l', o)
        end,
    })
end

function SetupGlobalOpenCodeKeymaps()
    RegisterWhichKeyGroup('to', 'Agent (Open Code)')

    -- Required on use so OpenCode's module only loads when needed.
    local function run(action)
        return function() require('opencode_terminal')[action]() end
    end

    Keymap('n', '<leader>too', run('toggle'), DefaultKeymapOpts('Toggle OpenCode'))
    Keymap('n', '<leader>tof', run('focus'), DefaultKeymapOpts('Focus OpenCode'))
    Keymap('n', '<leader>toC', run('continue_last'), DefaultKeymapOpts('Continue last session'))
    Keymap('n', '<leader>tob', run('add_file'), DefaultKeymapOpts('Add current buffer'))
    Keymap('v', '<leader>tos', run('send_selection'), DefaultKeymapOpts('Send selection'))
end

function SetupGlobalVcsKeymaps()
    RegisterWhichKeyGroup('tv', 'VCS / Review')

    Keymap('n', '<leader>tvt', function() require('changes_panel').toggle() end,
        DefaultKeymapOpts('Toggle changes panel'))
    Keymap('n', '<leader>tvd', '<cmd>DiffviewOpen<CR>', DefaultKeymapOpts('Diff working tree'))
    Keymap('n', '<leader>tvm', '<cmd>DiffviewOpen origin/HEAD...HEAD<CR>', DefaultKeymapOpts('Diff branch vs origin'))
    Keymap('n', '<leader>tvh', '<cmd>DiffviewFileHistory %<CR>', DefaultKeymapOpts('File history'))
    Keymap('n', '<leader>tvH', '<cmd>DiffviewFileHistory<CR>', DefaultKeymapOpts('Repo history'))
    Keymap('n', '<leader>tvc', '<cmd>DiffviewClose<CR>', DefaultKeymapOpts('Close diff view'))

    Keymap('n', '<leader>tvp', '<cmd>Gitsigns preview_hunk<CR>', DefaultKeymapOpts('Preview hunk'))
    Keymap('n', '<leader>tvs', '<cmd>Gitsigns stage_hunk<CR>', DefaultKeymapOpts('Stage / unstage hunk'))
    Keymap('n', '<leader>tvr', '<cmd>Gitsigns reset_hunk<CR>', DefaultKeymapOpts('Reset hunk'))
    Keymap('n', '<leader>tvb', '<cmd>Gitsigns blame_line<CR>', DefaultKeymapOpts('Blame line'))
    Keymap('n', ']h', '<cmd>Gitsigns next_hunk<CR>', DefaultKeymapOpts('Next hunk'))
    Keymap('n', '[h', '<cmd>Gitsigns prev_hunk<CR>', DefaultKeymapOpts('Prev hunk'))
end

function SetupGlobalSessionKeymaps()
    Keymap('n', '<leader>nl', function() require('persistence').load() end, DefaultKeymapOpts('Restore session (cwd)'))
    Keymap('n', '<leader>nL', function() require('persistence').select() end, DefaultKeymapOpts('Select a session'))
end
