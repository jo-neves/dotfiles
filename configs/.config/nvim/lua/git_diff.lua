-- Side-by-side diff of a file against HEAD, in the current tab.
-- Diffview needs its own tab, and gitsigns can't diff a deleted file.
local M = {}

---@class GitDiffView
---@field left integer window showing HEAD
---@field right integer window showing the working file
---@field head_buf integer buffer with HEAD's version
---@field group integer autocmd group

---@type GitDiffView?
local current = nil

--- Runs git in `dir`. Returns nil when git fails.
---
---@param dir string
---@param args string[]
---@return string?
local function git(dir, args)
    local result = vim.system(vim.list_extend({ 'git', '-C', dir }, args)):wait()
    if result.code ~= 0 then return nil end

    return result.stdout
end

--- Finds the closest folder that still exists: a deleted file's may not.
---
---@param path string
---@return string
local function existing_folder(path)
    local folder = vim.fs.dirname(path)
    while not vim.uv.fs_stat(folder) and folder ~= vim.fs.dirname(folder) do
        folder = vim.fs.dirname(folder)
    end

    return folder
end

--- Returns the name a renamed file has in HEAD, or nil if it wasn't renamed.
---
---@param folder string
---@param name string path relative to the repository root
---@return string?
local function name_before_rename(folder, name)
    local output = git(folder, { 'diff', '--name-status', '-M', '-z', '--diff-filter=R', 'HEAD' })
    if not output then return nil end

    -- Each entry is three fields: status, old name, new name.
    local fields = vim.split(output, '\0', { plain = true })
    for i = 1, #fields - 2, 3 do
        if fields[i + 2] == name then return fields[i + 1] end
    end

    return nil
end

--- Returns a file's content in HEAD as a checkout would write it, or nil if HEAD
--- doesn't have it. Plain `git show` skips filters such as Git LFS.
---
---@param folder string
---@param name string path relative to the repository root
---@return string?
local function head_content(folder, name)
    return git(folder, { 'cat-file', '--filters', 'HEAD:' .. name })
end

--- Returns the file's path from the repository root and its content in HEAD.
--- The content is empty for files HEAD doesn't have.
---
---@param path string
---@return string name
---@return string content
local function read_head(path)
    local folder = existing_folder(path)
    -- Asking git for the prefix keeps this right when `path` goes through a symlink.
    local prefix = vim.trim(git(folder, { 'rev-parse', '--show-prefix' }) or '')
    local name = prefix .. path:sub(#folder + 2)

    local content = head_content(folder, name)
    if content then return name, content end

    local old_name = name_before_rename(folder, name)
    if not old_name then return name, '' end

    return old_name, head_content(folder, old_name) or ''
end

--- Changes HEAD's content the way Neovim changes a file it opens. Otherwise
--- lines that are the same would show as different.
---
---@param content string
---@param working_buf integer
---@return string
local function as_opened(content, working_buf)
    local options = vim.bo[working_buf]
    if options.fileencoding ~= '' and options.fileencoding ~= 'utf-8' then
        content = vim.iconv(content, options.fileencoding, 'utf-8') or content
    end
    if options.bomb then content = content:gsub('^\239\187\191', '') end

    -- Like Neovim, treat a file as CRLF when every line ends that way.
    local _, line_ends = content:gsub('\n', '')
    local without_returns, carriage_returns = content:gsub('\r\n', '\n')
    if options.fileformat == 'dos' or carriage_returns == line_ends then return without_returns end

    return content
end

--- Creates a read-only buffer that disappears with its window.
---
---@param content string
---@return integer
local function scratch_buffer(content)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split((content:gsub('\n$', '')), '\n', { plain = true }))
    vim.bo[buf].bufhidden = 'wipe'
    vim.bo[buf].modifiable = false

    return buf
end

--- Returns a buffer with the working file, or an empty one if it was deleted.
--- A symlink shows the path it points to, which is what git compares.
---
---@param path string
---@return integer
local function working_buffer(path)
    local stat = vim.uv.fs_lstat(path)
    if not stat then return scratch_buffer('') end
    if stat.type == 'link' then return scratch_buffer(vim.uv.fs_readlink(path) or '') end

    local buf = vim.fn.bufadd(path)
    vim.bo[buf].buflisted = true

    return buf
end

--- Tells whether the tab has a window for files besides `win`. Side panels and
--- terminals don't count.
---
---@param win integer
---@return boolean
local function has_other_file_window(win)
    for _, other in ipairs(vim.api.nvim_tabpage_list_wins(vim.api.nvim_win_get_tabpage(win))) do
        local is_split = vim.api.nvim_win_get_config(other).relative == ''
        if other ~= win and is_split and vim.bo[vim.api.nvim_win_get_buf(other)].buftype == '' then return true end
    end

    return false
end

--- Tells whether `win` is open and shows `buf`.
---
---@param win integer
---@param buf integer
---@return boolean
local function shows(win, buf)
    return vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf
end

--- Ends the diff and keeps the working file open. Does nothing without a diff.
function M.close()
    if not current then return end

    local view = current
    current = nil
    vim.api.nvim_del_augroup_by_id(view.group)

    for _, win in ipairs({ view.left, view.right }) do
        if vim.api.nvim_win_is_valid(win) then
            vim.api.nvim_win_call(win, function() vim.cmd('diffoff') end)
        end
    end

    if shows(view.left, view.head_buf) then
        if vim.api.nvim_win_is_valid(view.right) or has_other_file_window(view.left) then
            vim.api.nvim_win_close(view.left, true)
        else
            -- Emptied rather than closed: panels and terminals would stretch into
            -- its space, and Neovim can't close the last window.
            vim.api.nvim_win_call(view.left, function() vim.cmd('enew') end)
        end
    end

    -- Still there when the user split HEAD's window. The next diff of the same
    -- file needs its name.
    if vim.api.nvim_buf_is_valid(view.head_buf) then
        vim.api.nvim_buf_delete(view.head_buf, { force = true })
    end
end

--- Ends the diff when either window closes or moves to another file, which the
--- other side would no longer match.
---
---@param view GitDiffView
---@param working_buf integer
local function watch(view, working_buf)
    -- Scheduled because windows can't be closed while one is closing.
    local function close_view()
        vim.schedule(function()
            if current == view then M.close() end
        end)
    end

    vim.api.nvim_create_autocmd('WinClosed', {
        group = view.group,
        pattern = { tostring(view.left), tostring(view.right) },
        callback = close_view,
    })
    vim.api.nvim_create_autocmd('BufWinEnter', {
        group = view.group,
        callback = function()
            if not shows(view.left, view.head_buf) or not shows(view.right, working_buf) then close_view() end
        end,
    })
    -- A saved session would restore HEAD's side as an empty file to edit.
    vim.api.nvim_create_autocmd('User', {
        group = view.group,
        pattern = 'PersistenceSavePre',
        callback = M.close,
    })
end

--- Shows HEAD's version of `path` next to the working file, which opens in `win`.
--- Replaces the diff that is already open, if any.
---
---@param path string absolute path
---@param win integer
function M.open(path, win)
    M.close()

    local name, content = read_head(path)
    local working_buf = working_buffer(path)
    vim.api.nvim_win_set_buf(win, working_buf)

    local head_buf = scratch_buffer(as_opened(content, working_buf))
    vim.api.nvim_buf_set_name(head_buf, 'HEAD:' .. name)
    vim.bo[head_buf].filetype = vim.filetype.match({ filename = path, buf = head_buf }) or ''
    vim.keymap.set('n', 'q', M.close, { buffer = head_buf, silent = true, desc = 'Close diff' })

    local head_win = vim.api.nvim_open_win(head_buf, false, { split = 'left', win = win })
    for _, diff_win in ipairs({ head_win, win }) do
        vim.api.nvim_win_call(diff_win, function() vim.cmd('diffthis') end)
    end
    vim.api.nvim_set_current_win(win)

    current = {
        left = head_win,
        right = win,
        head_buf = head_buf,
        group = vim.api.nvim_create_augroup('GitDiffView', { clear = true }),
    }
    watch(current, working_buf)
end

return M
