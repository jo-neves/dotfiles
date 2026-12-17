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

--- Shares the width between the other windows. Otherwise OpenCode takes it all
--- from its neighbour, which squeezes one side of a diff.
local function even_out()
    vim.cmd('horizontal wincmd =')
end

--- Lets a window that showed OpenCode be resized like any other again.
---
---@param win integer
local function unpin(win)
    vim.wo[win][0].winfixwidth = false
end

--- Moves to the session's window, adding it on the right when hidden.
local function show()
    local win = session_window()
    if win then
        vim.api.nvim_set_current_win(win)
    else
        win = vim.api.nvim_open_win(session.buf, true, {
            split = 'right',
            win = -1,
            width = math.floor(vim.o.columns * WIDTH),
        })
        -- `[0]` keeps this local. Windows opened later would inherit it otherwise.
        vim.wo[win][0].winfixwidth = true
        even_out()
    end
    vim.cmd('startinsert')
end

--- Hides the session, which keeps running.
---
---@param win integer
local function hide(win)
    if #vim.api.nvim_tabpage_list_wins(0) > 1 then
        vim.api.nvim_win_hide(win)
        even_out()
        return
    end

    -- Neovim can't hide the last window, so show an empty buffer instead.
    unpin(win)
    vim.api.nvim_win_call(win, function() vim.cmd('enew') end)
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
        on_exit = function()
            if session == started then session = nil end
            if not vim.api.nvim_buf_is_valid(buf) then return end

            vim.tbl_map(unpin, vim.fn.win_findbuf(buf))
            vim.api.nvim_buf_delete(buf, { force = true })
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
