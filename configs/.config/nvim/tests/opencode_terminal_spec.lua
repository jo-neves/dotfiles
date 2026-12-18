describe('opencode_terminal', function()
    local opencode, sent, notices, folder
    local original = { chansend = vim.fn.chansend, notify = vim.notify, path = vim.env.PATH, cwd = vim.fn.getcwd() }

    --- Windows showing a terminal.
    local function terminal_windows()
        return vim.tbl_filter(function(win)
            return vim.bo[vim.api.nvim_win_get_buf(win)].buftype == 'terminal'
        end, vim.api.nvim_tabpage_list_wins(0))
    end

    --- Arguments of every `opencode` run so far, one entry per run.
    local function runs(count)
        local log = folder .. '/runs'
        vim.wait(2000, function() return vim.fn.filereadable(log) == 1 and #vim.fn.readfile(log) >= count end)
        return vim.fn.filereadable(log) == 1 and vim.fn.readfile(log) or {}
    end

    --- Opens OpenCode and waits until it has drawn its prompt.
    local function open_and_wait()
        opencode.toggle()
        local buf = vim.api.nvim_get_current_buf()
        assert.is_true(vim.wait(2000, function()
            return vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == 'prompt'
        end))
    end

    --- Opens `name`, inside the folder OpenCode starts in, in the first window.
    local function edit(name)
        vim.cmd('wincmd t')
        vim.cmd.edit(folder .. '/' .. name)
    end

    before_each(function()
        sent, notices = {}, {}
        folder = vim.uv.fs_realpath(vim.fn.tempname():match('(.*)/')) .. '/opencode-' .. vim.uv.hrtime()
        vim.fn.mkdir(folder .. '/bin', 'p')
        -- Stands in for OpenCode: records its arguments and stays open.
        vim.fn.writefile({
            '#!/bin/sh',
            'echo "run $*" >> "' .. folder .. '/runs"',
            'while [ -e "' .. folder .. '/slow" ]; do sleep 0.05; done',
            'echo prompt',
            'exec cat',
        }, folder .. '/bin/opencode')
        vim.uv.fs_chmod(folder .. '/bin/opencode', 493) -- 0755
        vim.env.PATH = folder .. '/bin:' .. original.path

        vim.cmd('tabnew | tabonly')
        vim.cmd.cd(folder)
        package.loaded.opencode_terminal = nil
        opencode = require('opencode_terminal')
        vim.fn.chansend = function(_, text) table.insert(sent, text) end
        vim.notify = function(message, level) table.insert(notices, { message = message, level = level }) end
    end)

    after_each(function()
        vim.fn.chansend, vim.notify, vim.env.PATH = original.chansend, original.notify, original.path
        vim.cmd('stopinsert | silent! only | silent! %bwipeout!')
        vim.cmd.cd(original.cwd)
        vim.fn.delete(folder, 'rf')
    end)

    it('formats a file reference', function()
        assert.are.equal('@src/a.lua ', opencode.file_reference('src/a.lua'))
    end)

    it('formats a selection with its location', function()
        assert.are.equal('src/a.lua:1-2\nx\ny\n', opencode.selection_text('src/a.lua', 1, 2, { 'x', 'y' }))
    end)

    it('wraps text as a paste', function()
        assert.are.equal('\27[200~hi\27[201~', opencode.as_paste('hi'))
    end)

    it('keeps text from ending the paste early', function()
        assert.are.equal('\27[200~ab\27[201~', opencode.as_paste('a\27[201~b'))
        assert.are.equal('\27[200~ab\27[201~', opencode.as_paste('a\27[20\27[201~1~b'))
        assert.are.equal('\27[200~ab\27[201~', opencode.as_paste('a\rb'))
    end)

    it('opens on the right at 40% width', function()
        opencode.toggle()
        local windows = vim.api.nvim_tabpage_list_wins(0)
        assert.are.equal(2, #windows)
        assert.are.same({ windows[2] }, terminal_windows())
        assert.are.equal(math.floor(vim.o.columns * 0.4), vim.api.nvim_win_get_width(windows[2]))
        assert.are.equal(windows[2], vim.api.nvim_get_current_win())
    end)

    it('shares the remaining width evenly between the other windows', function()
        vim.o.columns = 160
        vim.cmd('vsplit')
        local left, right = unpack(vim.api.nvim_tabpage_list_wins(0))
        local function difference()
            return math.abs(vim.api.nvim_win_get_width(left) - vim.api.nvim_win_get_width(right))
        end

        opencode.toggle()
        assert.is_true(difference() <= 1)
        assert.are.equal(64, vim.api.nvim_win_get_width(0))
        opencode.toggle()
        assert.is_true(difference() <= 1)
    end)

    it('keeps the session when hidden and shown again', function()
        opencode.toggle()
        opencode.toggle()
        assert.are.equal(0, #terminal_windows())
        opencode.toggle()
        assert.are.equal(1, #terminal_windows())
        assert.are.same({ 'run ' }, runs(1))
    end)

    it('hides when it is the only window', function()
        opencode.toggle()
        vim.cmd('only')
        opencode.toggle()
        assert.are.equal(0, #terminal_windows())
        assert.is_false(vim.wo.winfixwidth)
    end)

    it('focuses a hidden session by showing it', function()
        opencode.toggle()
        opencode.toggle()
        opencode.focus()
        assert.are.same({ vim.api.nvim_get_current_win() }, terminal_windows())
    end)

    it('continues the last session', function()
        opencode.continue_last()
        assert.are.same({ 'run --continue' }, runs(1))
    end)

    it('does not start a second session from continue_last', function()
        opencode.toggle()
        vim.cmd('wincmd t')
        opencode.continue_last()
        assert.are.same({ vim.api.nvim_get_current_win() }, terminal_windows())
        assert.are.equal(1, #notices)
    end)

    it('adds the current file relative to where OpenCode started', function()
        open_and_wait()
        edit('src/a.lua')
        vim.cmd.cd(original.cwd)
        opencode.add_file()
        assert.are.same({ '\27[200~@src/a.lua \27[201~' }, sent)
        assert.are.same({ vim.api.nvim_get_current_win() }, terminal_windows())
    end)

    it('uses the full path for a file outside that folder', function()
        open_and_wait()
        vim.cmd('wincmd t')
        vim.cmd.edit('/elsewhere/a.lua')
        opencode.add_file()
        assert.are.same({ '\27[200~@/elsewhere/a.lua \27[201~' }, sent)
    end)

    it('sends the selected lines', function()
        open_and_wait()
        edit('a.lua')
        vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'one', 'two', 'three' })
        vim.api.nvim_win_set_cursor(0, { 3, 0 })
        vim.cmd('normal! Vk')
        opencode.send_selection()
        assert.are.same({ '\27[200~a.lua:2-3\ntwo\nthree\n\27[201~' }, sent)
    end)

    it('opens OpenCode instead of sending when it is not running', function()
        edit('a.lua')
        opencode.add_file()
        assert.are.equal(1, #terminal_windows())
        assert.are.equal(0, #sent)
        assert.are.equal(1, #notices)
    end)

    it('asks to retry while OpenCode is still starting', function()
        vim.fn.writefile({}, folder .. '/slow')
        opencode.toggle()
        edit('a.lua')
        opencode.add_file()
        assert.are.equal(0, #sent)
        assert.are.equal(1, #notices)

        vim.fn.delete(folder .. '/slow')
        assert.is_true(vim.wait(2000, function()
            opencode.add_file()
            return #sent == 1
        end))
    end)

    it('refuses to add a buffer with no file', function()
        open_and_wait()
        vim.cmd('wincmd t')
        opencode.add_file()
        assert.are.equal(0, #sent)
        assert.are.equal(1, #notices)
    end)

    it('reports a missing OpenCode', function()
        vim.env.PATH = '/nonexistent'
        opencode.toggle()
        assert.are.equal(0, #terminal_windows())
        assert.are.equal(1, #notices)
        assert.are.equal(vim.log.levels.ERROR, notices[1].level)
    end)

    it('closes when OpenCode exits and can start again', function()
        opencode.toggle()
        runs(1)
        vim.fn.jobstop(vim.bo.channel)
        assert.is_true(vim.wait(2000, function() return #terminal_windows() == 0 end))
        opencode.toggle()
        assert.are.equal(1, #terminal_windows())
        assert.are.equal(2, #runs(2))
    end)

    it('leaves a normal window behind when it exits as the only one', function()
        opencode.toggle()
        vim.cmd('only')
        runs(1)
        vim.fn.jobstop(vim.bo.channel)
        assert.is_true(vim.wait(2000, function() return #terminal_windows() == 0 end))
        assert.is_false(vim.wo.winfixwidth)
    end)

    it('leaves the regular terminal keys alone', function()
        require('toggleterm').setup()
        opencode.toggle()
        local opencode_buf = vim.api.nvim_get_current_buf()
        vim.cmd('ToggleTerm direction=horizontal')
        assert.are.equal(2, #terminal_windows())
        assert.are_not.equal(opencode_buf, vim.api.nvim_get_current_buf())
    end)

    it('hides next to a floating window when it is the only normal one', function()
        opencode.toggle()
        vim.cmd('only')
        vim.api.nvim_open_win(vim.api.nvim_create_buf(false, true), false,
            { relative = 'editor', row = 0, col = 0, width = 5, height = 1 })
        local ok, err = pcall(opencode.toggle)
        assert.is_true(ok, err)
        assert.are.equal(0, #terminal_windows())
    end)

    it('leaves the width of other terminals alone', function()
        vim.o.columns = 200
        vim.cmd('vsplit')
        vim.cmd('wincmd l')
        vim.cmd('terminal cat')
        local other = vim.api.nvim_get_current_win()
        vim.api.nvim_win_set_width(other, 80)
        vim.cmd('wincmd h')

        opencode.toggle()
        assert.are.equal(80, vim.api.nvim_win_get_width(other))
        opencode.toggle()
        assert.are.equal(80, vim.api.nvim_win_get_width(other))
    end)

    it('keeps a side panel from taking over when it is the only window beside', function()
        vim.o.columns = 200
        vim.cmd('topleft vnew')
        local panel = vim.api.nvim_get_current_win()
        vim.api.nvim_win_set_width(panel, 40)
        vim.wo[panel].winfixwidth = true
        vim.cmd('wincmd l')
        local file = vim.api.nvim_get_current_win()

        opencode.toggle()
        vim.api.nvim_win_close(file, true)
        opencode.toggle()
        assert.are.equal(0, #terminal_windows())
        assert.are.equal(2, #vim.api.nvim_tabpage_list_wins(0))
        assert.are.equal(40, vim.api.nvim_win_get_width(panel))
    end)

    it('shows what OpenCode printed when it fails to start', function()
        vim.fn.writefile({ '#!/bin/sh', 'echo boom', 'exit 1' }, folder .. '/bin/opencode')
        opencode.toggle()
        assert.is_true(vim.wait(3000, function() return #notices > 0 end))
        assert.are.equal(vim.log.levels.ERROR, notices[1].level)
        assert.is_truthy(notices[1].message:find('boom', 1, true))
        assert.are.equal(0, #terminal_windows())
    end)

    it('hides before a session is saved', function()
        open_and_wait()
        vim.api.nvim_exec_autocmds('User', { pattern = 'PersistenceSavePre' })
        assert.are.equal(0, #terminal_windows())
    end)

    it('maps the <leader>to menu', function()
        require('keymap_menu_setup.agent_keymaps')
        SetupGlobalOpenCodeKeymaps()
        for _, key in ipairs({ 'o', 'f', 'C', 'b' }) do
            assert.are_not.same({}, vim.fn.maparg('<leader>to' .. key, 'n', false, true))
        end
        assert.are_not.same({}, vim.fn.maparg('<leader>tos', 'x', false, true))
    end)
end)
