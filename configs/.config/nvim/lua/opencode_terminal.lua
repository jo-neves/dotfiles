-- Runs the OpenCode CLI in a split and puts files and selections in its prompt.
-- It drives the terminal, not OpenCode's server, whose API changes between versions.
-- toggleterm isn't used because its keys act on every window it owns, so the
-- regular terminal keys would hide and reopen OpenCode.
local M = {}

local WIDTH = 0.40
local PASTE_START, PASTE_END = '\27[200~', '\27[201~'

---@class OpenCodeSession
---@field buf integer
---@field job integer
---@field dir string folder it started in

--- The running session, if any. It may be hidden.
---@type OpenCodeSession?
local session = nil

--- Text that mentions a file in an OpenCode prompt.
---
---@param path string
---@return string
function M.file_reference(path)
    return '@' .. path .. ' '
end

--- Selected text, preceded by where it comes from.
---
---@param path string
---@param first integer
---@param last integer
---@param lines string[]
---@return string
function M.selection_text(path, first, last, lines)
    return string.format('%s:%d-%d\n%s\n', path, first, last, table.concat(lines, '\n'))
end

--- Marks text as pasted, so OpenCode keeps its line breaks in the prompt
--- instead of submitting it.
---
---@param text string
---@return string
function M.as_paste(text)
    text = text:gsub('\r', '')
    -- Repeated because removing one end marker can join the halves of another.
    local removed
    repeat
        text, removed = text:gsub(vim.pesc(PASTE_END), '')
    until removed == 0

    return PASTE_START .. text .. PASTE_END
end

--- Returns the window showing the session in this tab, or nil when hidden.
---
---@return integer?
local function session_window()
    local win = vim.fn.bufwinid(session.buf)
    if win == -1 then return nil end

    return win
end

--- Windows of a tab, without floating ones.
---
---@param tab integer
---@return integer[]
local function splits(tab)
    return vim.tbl_filter(function(win)
        return vim.api.nvim_win_get_config(win).relative == ''
    end, vim.api.nvim_tabpage_list_wins(tab))
end

--- Runs `change`, then shares the width between the tab's file windows.
--- Otherwise OpenCode takes it all from its neighbour, which squeezes one side
--- of a diff. Other terminals beside the files, such as Claude Code, keep theirs.
---
---@param tab integer
---@param change fun()
local function share_width(tab, change)
    local pinned = vim.tbl_filter(function(win)
        return vim.bo[vim.api.nvim_win_get_buf(win)].buftype == 'terminal'
            and vim.api.nvim_win_get_width(win) < vim.o.columns
            and not vim.wo[win].winfixwidth
    end, splits(tab))

    for _, win in ipairs(pinned) do vim.wo[win][0].winfixwidth = true end
    change()
    vim.api.nvim_win_call(splits(tab)[1], function() vim.cmd('horizontal wincmd =') end)
    for _, win in ipairs(pinned) do vim.wo[win][0].winfixwidth = false end
end

--- Widths of the other windows from before OpenCode showed, by OpenCode window.
---@type table<integer, table<integer, integer>>
local widths_before = {}

--- Puts back the widths from before OpenCode showed, unless windows were opened
--- or closed since.
---
---@param tab integer
---@param widths table<integer, integer>?
local function restore_widths(tab, widths)
    local wins = splits(tab)
    if not widths or #wins ~= vim.tbl_count(widths) then return end
    if vim.iter(wins):any(function(win) return not widths[win] end) then return end

    -- Twice, because setting one width also moves its neighbour's edge.
    for _ = 1, 2 do
        for _, win in ipairs(wins) do vim.api.nvim_win_set_width(win, widths[win]) end
    end
end

--- Moves to the session's window, adding it on the right when hidden.
local function show()
    local win = session_window()
    if not win then
        local tab = vim.api.nvim_get_current_tabpage()
        local widths = {}
        for _, other in ipairs(splits(tab)) do widths[other] = vim.api.nvim_win_get_width(other) end

        share_width(tab, function()
            win = vim.api.nvim_open_win(session.buf, true, {
                split = 'right',
                win = -1,
                width = math.floor(vim.o.columns * WIDTH),
            })
            -- `[0]` keeps this local. Windows opened later would inherit it otherwise.
            vim.wo[win][0].winfixwidth = true
        end)
        widths_before[win] = widths
    end
    vim.api.nvim_set_current_win(win)
    vim.cmd('startinsert')
end

--- Takes the session out of a window. The session keeps running.
---
---@param win integer
local function hide(win)
    local tab = vim.api.nvim_win_get_tabpage(win)
    local widths = widths_before[win]
    widths_before[win] = nil

    local can_grow = vim.iter(splits(tab)):any(function(other)
        return other ~= win and not vim.wo[other].winfixwidth
    end)
    if can_grow then
        share_width(tab, function() vim.api.nvim_win_hide(win) end)
        restore_widths(tab, widths)
        return
    end

    -- Emptied rather than closed: side panels would stretch into its space, and
    -- Neovim can't close the last window.
    vim.wo[win][0].winfixwidth = false
    vim.api.nvim_win_call(win, function() vim.cmd('enew') end)
end

--- Returns the last lines OpenCode printed, such as an error.
---
---@param buf integer
---@return string
local function last_output(buf)
    local lines = vim.tbl_filter(function(line)
        return line:find('%S') ~= nil
    end, vim.api.nvim_buf_get_lines(buf, 0, -1, false))

    return table.concat(vim.list_slice(lines, math.max(1, #lines - 9)), '\n')
end

--- Starts a session with `command` and shows it.
---
---@param command string[]
---@return boolean started
local function start(command)
    if vim.fn.executable(command[1]) == 0 then
        vim.notify("OpenCode isn't installed. Install it, then try again.", vim.log.levels.ERROR)
        return false
    end

    local buf = vim.api.nvim_create_buf(false, true)
    local started = { buf = buf, dir = vim.fn.getcwd() }
    session = started
    show()
    started.job = vim.fn.jobstart(command, {
        term = true,
        cwd = started.dir,
        on_exit = function(_, code)
            if session == started then session = nil end
            if not vim.api.nvim_buf_is_valid(buf) then return end

            -- Read first: the text goes away with the buffer.
            local output = last_output(buf)
            vim.tbl_map(hide, vim.fn.win_findbuf(buf))
            vim.api.nvim_buf_delete(buf, { force = true })
            if code == 0 then return end

            vim.notify(
                'OpenCode stopped unexpectedly. Fix the problem below, then open it again.\n' .. output,
                vim.log.levels.ERROR
            )
        end,
    })
    -- A saved session would start another OpenCode, which this module can't control.
    vim.api.nvim_create_autocmd('User', {
        group = vim.api.nvim_create_augroup('OpenCodeSession', { clear = true }),
        pattern = 'PersistenceSavePre',
        callback = function()
            if vim.api.nvim_buf_is_valid(buf) then vim.tbl_map(hide, vim.fn.win_findbuf(buf)) end
        end,
    })

    return true
end

--- Returns the current file as OpenCode should see it, or nil without a file.
--- Relative to where OpenCode started: Neovim's directory may have changed since.
---
---@return string?
local function current_file()
    local path = vim.api.nvim_buf_get_name(0)
    if path == '' or vim.bo.buftype ~= '' then
        vim.notify('This buffer has no file to add. Save it first.', vim.log.levels.WARN)
        return nil
    end

    return vim.fs.relpath(session.dir, path) or path
end

--- Tells whether OpenCode has drawn anything yet.
---
---@return boolean
local function has_drawn()
    local lines = vim.api.nvim_buf_get_lines(session.buf, 0, -1, false)
    return vim.iter(lines):any(function(line) return line:find('%S') ~= nil end)
end

--- Makes sure OpenCode can take text. Starts it when needed, but then the user
--- has to retry: text sent before its prompt appears would be lost.
---
---@return boolean
local function ready()
    if session and has_drawn() then return true end

    if session or start({ 'opencode' }) then
        vim.notify('OpenCode is starting. Try again when its prompt appears.', vim.log.levels.INFO)
    end

    return false
end

--- Puts text in the prompt without submitting it, then focuses OpenCode.
---
---@param text string
local function paste(text)
    vim.fn.chansend(session.job, M.as_paste(text))
    M.focus()
end

--- Shows or hides OpenCode, starting it when needed.
function M.toggle()
    if not session then
        start({ 'opencode' })
        return
    end

    local win = session_window()
    if win then
        hide(win)
        return
    end

    show()
end

--- Moves to OpenCode, starting it when needed.
function M.focus()
    if not session then
        start({ 'opencode' })
        return
    end

    show()
end

--- Starts OpenCode with the last session.
function M.continue_last()
    if not session then
        start({ 'opencode', '--continue' })
        return
    end

    M.focus()
    vim.notify('OpenCode is already running. Exit it first to continue your last session.', vim.log.levels.WARN)
end

--- Adds the current file to the prompt.
function M.add_file()
    if not ready() then return end

    local path = current_file()
    if not path then return end

    paste(M.file_reference(path))
end

--- Adds the visual selection to the prompt.
function M.send_selection()
    if not ready() then return end

    local path = current_file()
    if not path then return end

    local from, to = vim.fn.getpos('v'), vim.fn.getpos('.')
    local lines = vim.fn.getregion(from, to, { type = vim.fn.mode() })
    vim.api.nvim_feedkeys(vim.keycode('<Esc>'), 'nx', false)

    paste(M.selection_text(path, math.min(from[2], to[2]), math.max(from[2], to[2]), lines))
end

return M
