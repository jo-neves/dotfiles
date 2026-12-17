-- Side-by-side diff of a file against HEAD, in the current tab.
-- Diffview needs its own tab, and gitsigns can't diff a deleted file.
local M = {}

---@class GitDiffView
---@field left integer window showing HEAD
---@field right integer window showing the working file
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

    local content = git(folder, { 'show', 'HEAD:' .. name })
    if content then return name, content end

    local old_name = name_before_rename(folder, name)
    if not old_name then return name, '' end

    return old_name, git(folder, { 'show', 'HEAD:' .. old_name }) or ''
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
---
---@param path string
---@return integer
local function working_buffer(path)
    if not vim.uv.fs_stat(path) then return scratch_buffer('') end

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

    if not vim.api.nvim_win_is_valid(view.left) then return end
    if vim.api.nvim_win_is_valid(view.right) or has_other_file_window(view.left) then
        vim.api.nvim_win_close(view.left, true)
        return
    end

    -- Emptied rather than closed: panels and terminals would stretch into its
    -- space, and Neovim can't close the last window.
    vim.api.nvim_win_call(view.left, function() vim.cmd('enew') end)
end

--- Ends the diff when either window closes or the working window moves to
--- another file, which HEAD's side would no longer match.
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
            if not vim.api.nvim_win_is_valid(view.right) then return end
            if vim.api.nvim_win_get_buf(view.right) ~= working_buf then close_view() end
        end,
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

    -- Neovim hides the carriage returns of the working file, so match it.
    if vim.bo[working_buf].fileformat == 'dos' then content = content:gsub('\r\n', '\n') end

    local head_buf = scratch_buffer(content)
    vim.api.nvim_buf_set_name(head_buf, 'HEAD:' .. name)
    vim.bo[head_buf].filetype = vim.filetype.match({ filename = path, buf = head_buf }) or ''
    vim.keymap.set('n', 'q', M.close, { buffer = head_buf, silent = true, desc = 'Close diff' })

    local head_win = vim.api.nvim_open_win(head_buf, false, { split = 'left', win = win })
    for _, diff_win in ipairs({ head_win, win }) do
        vim.api.nvim_win_call(diff_win, function() vim.cmd('diffthis') end)
    end
    vim.api.nvim_set_current_win(win)

    current = { left = head_win, right = win, group = vim.api.nvim_create_augroup('GitDiffView', { clear = true }) }
    watch(current, working_buf)
end

return M
