local git_repo = dofile('tests/git_repo.lua')

describe('git_diff', function()
    local git_diff, repo

    --- Windows in diff mode, ordered left to right.
    local function diff_windows()
        return vim.tbl_filter(function(win) return vim.wo[win].diff end, vim.api.nvim_tabpage_list_wins(0))
    end

    local function lines(side)
        local windows = diff_windows()
        assert.are.equal(2, #windows)
        local win = side == 'left' and windows[1] or windows[2]
        return vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
    end

    local function open(name)
        git_diff.open(repo.path(name), vim.api.nvim_get_current_win())
    end

    before_each(function()
        vim.cmd('silent! tabonly | silent! only | enew')
        package.loaded.git_diff = nil
        git_diff = require('git_diff')
        repo = git_repo.create({ ['a.txt'] = 'a\n', ['dir/b.txt'] = 'b\n', ['with space.txt'] = 'a\n' })
    end)

    after_each(function()
        git_diff.close()
        vim.cmd('silent! %bwipeout!')
        repo.destroy()
    end)

    it('shows HEAD on the left and the working file on the right', function()
        repo.write('a.txt', 'a\nb\n')
        open('a.txt')
        assert.are.same({ 'a' }, lines('left'))
        assert.are.same({ 'a', 'b' }, lines('right'))
        assert.are.equal(diff_windows()[2], vim.api.nvim_get_current_win())
    end)

    it('shows an empty left side for an untracked file', function()
        repo.write('new.txt', 'n\n')
        open('new.txt')
        assert.are.same({ '' }, lines('left'))
        assert.are.same({ 'n' }, lines('right'))
    end)

    it('shows an empty right side for a deleted file', function()
        repo.git('rm', '-q', 'a.txt')
        open('a.txt')
        assert.are.same({ 'a' }, lines('left'))
        assert.are.same({ '' }, lines('right'))
    end)

    it('shows a file whose folder was deleted too', function()
        repo.git('rm', '-q', 'dir/b.txt')
        assert.is_nil(vim.uv.fs_stat(repo.path('dir')))
        open('dir/b.txt')
        assert.are.same({ 'b' }, lines('left'))
    end)

    it('shows the old content for a staged rename', function()
        repo.git('mv', 'a.txt', 'renamed.txt')
        open('renamed.txt')
        assert.are.same({ 'a' }, lines('left'))
    end)

    it('handles a path containing spaces', function()
        repo.write('with space.txt', 'changed\n')
        open('with space.txt')
        assert.are.same({ 'a' }, lines('left'))
        assert.are.same({ 'changed' }, lines('right'))
    end)

    it('ignores line endings the working file shares with HEAD', function()
        repo.git('config', 'core.autocrlf', 'false')
        repo.write('crlf.txt', 'a\r\nb\r\n')
        repo.git('add', 'crlf.txt')
        repo.commit()
        open('crlf.txt')
        assert.are.same({ 'a', 'b' }, lines('left'))
    end)

    it('replaces the previous diff', function()
        open('a.txt')
        open('dir/b.txt')
        assert.are.same({ 'b' }, lines('left'))
        assert.are.equal(2, #vim.api.nvim_tabpage_list_wins(0))
    end)

    it('closes the HEAD side and keeps the working file', function()
        open('a.txt')
        git_diff.close()
        assert.are.equal(0, #diff_windows())
        assert.are.equal(1, #vim.api.nvim_tabpage_list_wins(0))
        assert.are.equal('a.txt', vim.fn.expand('%:t'))
    end)

    for index, side in ipairs({ 'left', 'right' }) do
        it('ends diff mode when the ' .. side .. ' window is closed', function()
            open('a.txt')
            vim.api.nvim_win_close(diff_windows()[index], true)
            vim.wait(200, function() return #diff_windows() == 0 end)
            assert.are.equal(0, #diff_windows())
            assert.are.equal(1, #vim.api.nvim_tabpage_list_wins(0))
        end)
    end

    it('ends the diff when another file is opened in the working window', function()
        open('a.txt')
        vim.cmd.edit(vim.fn.fnameescape(repo.path('dir/b.txt')))
        vim.wait(200, function() return #diff_windows() == 0 end)
        assert.are.equal(0, #diff_windows())
        assert.are.equal('b.txt', vim.fn.expand('%:t'))
    end)
end)
