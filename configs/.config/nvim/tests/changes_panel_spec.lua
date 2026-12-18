local git_repo = dofile('tests/git_repo.lua')

describe('changes_panel', function()
    local panel = require('changes_panel')
    local start_dir = vim.fn.getcwd()
    local repo

    local function panel_window()
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'neo-tree' then return win end
        end
    end

    --- Line number of `name` in the panel, or nil.
    local function line_of(name)
        local win = panel_window()
        if not win then return nil end

        for number, line in ipairs(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)) do
            if line:find(name, 1, true) then return number end
        end
    end

    local function open_panel()
        panel.toggle()
        assert.is_true(vim.wait(3000, function() return line_of('changed.txt') ~= nil end))
    end

    local function press_enter_on(name)
        vim.api.nvim_set_current_win(panel_window())
        vim.api.nvim_win_set_cursor(0, { line_of(name), 0 })
        vim.api.nvim_feedkeys(vim.keycode('<CR>'), 'x', false)
    end

    local function diff_windows()
        return vim.tbl_filter(function(win) return vim.wo[win].diff end, vim.api.nvim_tabpage_list_wins(0))
    end

    panel.setup()
    vim.cmd('runtime plugin/neo-tree.lua')

    before_each(function()
        vim.cmd('silent! only | enew')
        repo = git_repo.create({ ['changed.txt'] = 'a\n', ['clean.txt'] = 'c\n', ['folder/inner.txt'] = 'i\n' })
        repo.write('changed.txt', 'a\nb\n')
        repo.write('folder/inner.txt', 'changed\n')
        vim.cmd.cd(repo.path(''))
    end)

    after_each(function()
        require('git_diff').close()
        if panel_window() then panel.toggle() end
        vim.cmd.cd(start_dir)
        vim.cmd('silent! only | silent! %bwipeout!')
        repo.destroy()
    end)

    it('lists only changed files', function()
        open_panel()
        assert.is_not_nil(line_of('inner.txt'))
        assert.is_nil(line_of('clean.txt'))
    end)

    it('toggles closed', function()
        open_panel()
        panel.toggle()
        assert.is_nil(panel_window())
    end)

    it('opens a diff for the file under the cursor', function()
        open_panel()
        press_enter_on('changed.txt')
        assert.are.equal(2, #diff_windows())
        assert.are.equal('changed.txt', vim.fn.expand('%:t'))
        assert.is_not_nil(panel_window())
    end)

    it('reuses the same windows for the next file', function()
        open_panel()
        press_enter_on('changed.txt')
        press_enter_on('inner.txt')
        assert.are.equal(2, #diff_windows())
        assert.are.equal('inner.txt', vim.fn.expand('%:t'))
        assert.are.equal(3, #vim.api.nvim_tabpage_list_wins(0))
    end)

    it('folds a folder instead of opening a diff', function()
        open_panel()
        press_enter_on('folder')
        assert.is_true(vim.wait(1000, function() return line_of('inner.txt') == nil end))
        assert.are.equal(0, #diff_windows())
    end)

    it('keeps folders folded when the list refreshes', function()
        open_panel()
        press_enter_on('folder')
        repo.write('clean.txt', 'edited\n')
        vim.api.nvim_exec_autocmds('TermLeave', {})
        assert.is_true(vim.wait(3000, function() return line_of('clean.txt') ~= nil end))
        assert.is_nil(line_of('inner.txt'))

        press_enter_on('folder')
        assert.is_not_nil(line_of('inner.txt'))
    end)

    it('keeps the layout when the working file is closed', function()
        vim.o.columns = 200
        open_panel()
        local panel_width = vim.api.nvim_win_get_width(panel_window())
        press_enter_on('changed.txt')
        vim.cmd('quit')
        vim.wait(500, function() return #diff_windows() == 0 end)
        assert.are.equal(panel_width, vim.api.nvim_win_get_width(panel_window()))
        assert.are.equal(2, #vim.api.nvim_tabpage_list_wins(0))

        press_enter_on('inner.txt')
        assert.are.equal(2, #diff_windows())
        assert.are.equal(panel_width, vim.api.nvim_win_get_width(panel_window()))
    end)

    it('leaves a terminal alone when it is the only other window', function()
        vim.cmd('terminal cat')
        local terminal_win, terminal_buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
        open_panel()
        press_enter_on('changed.txt')
        assert.are.equal(2, #diff_windows())
        assert.are.equal(terminal_buf, vim.api.nvim_win_get_buf(terminal_win))
    end)

    it('refreshes after an outside edit', function()
        open_panel()
        repo.write('clean.txt', 'edited\n')
        vim.api.nvim_exec_autocmds('TermLeave', {})
        assert.is_true(vim.wait(3000, function() return line_of('clean.txt') ~= nil end))
    end)

    it('does not replace the file explorer with a diff', function()
        vim.cmd('vsplit')
        local explorer_buf = vim.api.nvim_create_buf(false, true)
        vim.bo[explorer_buf].filetype = 'NvimTree'
        vim.api.nvim_win_set_buf(0, explorer_buf)
        local explorer_win = vim.api.nvim_get_current_win()
        open_panel()
        press_enter_on('changed.txt')
        assert.are.equal(2, #diff_windows())
        assert.are.equal(explorer_buf, vim.api.nvim_win_get_buf(explorer_win))
    end)

    it('follows the working directory to another repository', function()
        local other = git_repo.create({ ['other.txt'] = 'o\n' })
        other.write('other.txt', 'changed\n')
        open_panel()
        vim.cmd.cd(other.path(''))
        local followed = vim.wait(3000, function() return line_of('other.txt') ~= nil end)
        local still_old = line_of('changed.txt') ~= nil
        vim.cmd.cd(repo.path(''))
        other.destroy()
        assert.is_true(followed)
        assert.is_false(still_old)
    end)

    it('says so when the folder is not in a repository', function()
        local notices, original = {}, vim.notify
        vim.notify = function(message, level) table.insert(notices, { message = message, level = level }) end
        local outside = vim.fn.tempname()
        vim.fn.mkdir(outside, 'p')
        vim.cmd.cd(outside)
        panel.toggle()
        vim.notify = original
        vim.cmd.cd(repo.path(''))
        vim.fn.delete(outside, 'rf')
        assert.is_nil(panel_window())
        assert.are.equal(1, #notices)
    end)

    it('explains a folder that is its own repository', function()
        local nested = repo.path('nested')
        vim.fn.mkdir(nested, 'p')
        local function git(...) vim.system({ 'git', '-C', nested, ... }):wait() end
        git('init', '-q')
        vim.fn.writefile({ 'x' }, nested .. '/n.txt')
        git('add', '.')
        git('-c', 'user.name=t', '-c', 'user.email=t@example.com', 'commit', '-qm', 'n')
        open_panel()
        assert.is_true(vim.wait(3000, function() return line_of('nested') ~= nil end))

        local notices, original = {}, vim.notify
        vim.notify = function(message) table.insert(notices, message) end
        press_enter_on('nested')
        vim.notify = original
        assert.are.equal(1, #notices)
        assert.are.equal(0, #diff_windows())
    end)

    it('maps <leader>tvt to the panel', function()
        require('keymap_menu_setup.agent_keymaps')
        SetupGlobalVcsKeymaps()
        vim.fn.maparg('<leader>tvt', 'n', false, true).callback()
        assert.is_true(vim.wait(3000, function() return line_of('changed.txt') ~= nil end))
    end)
end)
