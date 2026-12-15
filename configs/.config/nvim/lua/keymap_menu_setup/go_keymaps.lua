function SetupGlobalGoKeymaps()
    RegisterWhichKeyGroup('g', 'Go')

    -- Window movement
    RegisterWhichKeyGroup('gb', 'Bookmarks')

    RegisterWhichKeyGroup('gw', 'Window')
    Keymap('n', '<C-h>', '<C-w>h', DefaultKeymapOpts('Jump to left window'))
    Keymap('n', '<leader>gwh', '<C-w>h', DefaultKeymapOpts('Left (C-h)'))
    Keymap('n', '<C-j>', '<C-w>j', DefaultKeymapOpts('Jump to down window'))
    Keymap('n', '<leader>gwj', '<C-w>j', DefaultKeymapOpts('Down (C-j)'))
    Keymap('n', '<C-k>', '<C-w>k', DefaultKeymapOpts('Jump to upper window'))
    Keymap('n', '<leader>gwk', '<C-w>k', DefaultKeymapOpts('Upper (C-k)'))
    Keymap('n', '<C-l>', '<C-w>l', DefaultKeymapOpts('Jump to right window'))
    Keymap('n', '<leader>gwl', '<C-w>l', DefaultKeymapOpts('Right (C-l)'))
    --

    -- Window resizing
    Keymap('n', '<C-Up>', ':resize -2<CR>', DefaultKeymapOpts())
    Keymap('n', '<C-Down>', ':resize +2<CR>', DefaultKeymapOpts())
    Keymap('n', '<C-Left>', ':vertical resize -2<CR>', DefaultKeymapOpts())
    Keymap('n', '<C-Right>', ':vertical resize +2<CR>', DefaultKeymapOpts())
    --
end

function SetupGxKeymaps()
    RegisterWhichKeyKeyMap('n', '<leader>gl', ':normal gx<CR>', 'Open link under cursor')
end

function SetupBufferlineKeymaps()
    -- Cycle buffers.
    Keymap('n', '<S-h>', ':BufferLineCyclePrev<CR>', DefaultKeymapOpts())
    Keymap('n', '<S-l>', ':BufferLineCycleNext<CR>', DefaultKeymapOpts())
    --

    -- Move the buffers.
    Keymap('n', '<C-S-h>', ':BufferLineMovePrev<CR>', DefaultKeymapOpts())
    Keymap('n', '<C-S-l>', ':BufferLineMoveNext<CR>', DefaultKeymapOpts())
    --
end

function SetupTelescopeBookmarkKeymaps(telescope)
    Keymap('n', '<leader>gbs', telescope.extensions.bookmarks.list,
        DefaultKeymapOpts('Search'))
end

function SetupBookmarkKeymaps(bookmarks)
    Keymap('n', '<leader>gbb', bookmarks.bookmark_toggle,
        DefaultKeymapOpts('Add or remove bookmark at current line'))
    Keymap('n', '<leader>gbi', bookmarks.bookmark_ann,
        DefaultKeymapOpts('Add or edit mark annotation at current line'))
    Keymap('n', '<leader>gbc', bookmarks.bookmark_clean,
        DefaultKeymapOpts('Clean all marks in local buffer'))
    Keymap('n', '<leader>gbn', bookmarks.bookmark_next,
        DefaultKeymapOpts('Jump to next mark in local buffer'))
    Keymap('n', '<leader>gbp', bookmarks.bookmark_prev,
        DefaultKeymapOpts('Jump to previous mark in local buffer'))
    Keymap('n', '<leader>gbl', bookmarks.bookmark_list,
        DefaultKeymapOpts('Show marked file list in quickfix window'))
    Keymap('n', '<leader>gbx', bookmarks.bookmark_clear_all, DefaultKeymapOpts('Removes all bookmarks'))
end
