function SetupGlobalCodeEditKeymaps()
    RegisterWhichKeyGroup('l', 'Code & LSP')
    RegisterWhichKeyGroup('ll', 'Diagnostics')
end

function SetupLspKeymaps()
    -- See `:help vim.lsp.*` for documentation on any of the below functions
    Keymap('n', 'K', vim.lsp.buf.hover, DefaultKeymapOpts('Symbol Info'))
    Keymap('n', '<leader>lK', vim.lsp.buf.hover, DefaultKeymapOpts('Symbol Info'))
    Keymap('n', 'gD', vim.lsp.buf.declaration, DefaultKeymapOpts('Goto Symbol Declaration'))
    Keymap('n', '<leader>lD', vim.lsp.buf.declaration, DefaultKeymapOpts('Goto Symbol Declaration'))
    Keymap('n', 'gd', vim.lsp.buf.definition, DefaultKeymapOpts('Goto Symbol Definition'))
    Keymap('n', '<leader>ld', vim.lsp.buf.definition, DefaultKeymapOpts('Goto Symbol Definition'))
    Keymap('n', 'gi', vim.lsp.buf.implementation, DefaultKeymapOpts('Goto Symbol Implementation'))
    Keymap('n', '<leader>li', vim.lsp.buf.implementation, DefaultKeymapOpts('Goto Symbol Implementation'))
    Keymap('n', '<leader>lr', vim.lsp.buf.references, DefaultKeymapOpts('Symbol References'))
    Keymap('n', '<leader>lR', vim.lsp.buf.rename, DefaultKeymapOpts('Rename Symbol'))
    Keymap('n', '<leader>lf', vim.lsp.buf.format, DefaultKeymapOpts('Format'))
    Keymap('n', '<leader>la', vim.lsp.buf.code_action, DefaultKeymapOpts('Code Action'))
    Keymap('n', '<S-k>', vim.lsp.buf.signature_help, DefaultKeymapOpts('Signature Help'))
end

function SetupDiagnosticKeymaps()
    -- See `:help vim.diagnostic.*` for documentation on any of the below functions
    Keymap('n', '<leader>le', vim.diagnostic.open_float, DefaultKeymapOpts('Open Diagnostic'))
    Keymap('n', '[d', function() vim.diagnostic.jump({ count = -1 }) end, DefaultKeymapOpts('Prev Diagnostic'))
    Keymap('n', ']d', function() vim.diagnostic.jump({ count = 1 }) end, DefaultKeymapOpts('Next Diagnostic'))
    Keymap('n', '<leader>lq', vim.diagnostic.setloclist, DefaultKeymapOpts('Diagnostics to Loclist'))
end

function SetupCodeActionKeymaps()
    Keymap('n', '<leader>la', ':CodeActionMenu<CR>', DefaultKeymapOpts('Code action'))
end

function SetupTroubleKeymaps()
    Keymap('n', '<leader>llt', '<cmd>Trouble diagnostics toggle<cr>', DefaultKeymapOpts('Diagnostics'))
    Keymap('n', '<leader>llb', '<cmd>Trouble diagnostics toggle filter.buf=0<cr>',
        DefaultKeymapOpts('Buffer Diagnostics'))
    Keymap('n', '<leader>lls', '<cmd>Trouble symbols toggle focus=false<cr>',
        DefaultKeymapOpts('Toggle Symbols'))
    Keymap('n', '<leader>llL', '<cmd>Trouble loclist toggle<cr>', DefaultKeymapOpts('Location List'))
    Keymap('n', '<leader>llq', '<cmd>Trouble qflist toggle<cr>', DefaultKeymapOpts('Quickfix List'))
    Keymap(
        'n',
        '<leader>lll',
        '<cmd>Trouble lsp toggle focus=false win.position=right<cr>',
        DefaultKeymapOpts('Toggle LSP Definitions / references / ...'))
end
