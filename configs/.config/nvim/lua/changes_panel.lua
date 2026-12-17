-- Side panel with the changed files of the git repository, as a folder tree.
local M = {}

--- Returns a window the diff can use, adding one when only the panel and
--- windows that must keep their content (such as terminals) are open.
---
---@param state table neo-tree state
---@return integer
local function diff_window(state)
    local win, is_panel = require('neo-tree.utils').get_appropriate_window(state)
    if not is_panel then return win end

    return vim.api.nvim_open_win(vim.api.nvim_create_buf(false, true), false, { split = 'right', win = win })
end

--- Opens the diff of the file under the cursor, or folds the folder.
---
---@param state table neo-tree state
function M.open_diff(state)
    local node = state.tree:get_node()
    if not node then return end

    if node.type == 'directory' then
        require('neo-tree.sources.common.commands').toggle_node(state)
        return
    end
    if node.type ~= 'file' then return end

    local git_diff = require('git_diff')
    -- Closed first so the window showing HEAD is never picked for the next file.
    git_diff.close()
    git_diff.open(node.path, diff_window(state))
end

--- Keeps folded folders folded: neo-tree expands every folder on each reload.
---
---@param state table neo-tree state, still holding the tree from before the reload
local function keep_folds(state)
    if not state.tree or not state.default_expanded_nodes then return end

    state.default_expanded_nodes = vim.tbl_filter(function(id)
        local node = state.tree:get_node(id)
        return not node or node:is_expanded()
    end, state.default_expanded_nodes)
end

--- Reloads the list of changed files.
function M.refresh()
    local events = require('neo-tree.events')
    events.fire_event(events.GIT_EVENT)
end

--- Opens or closes the panel for the repository of the current directory.
function M.toggle()
    require('neo-tree.command').execute({
        source = 'git_status',
        position = 'left',
        toggle = true,
        -- Without it the panel keeps showing the first repository it opened.
        dir = vim.fn.getcwd(),
    })
end

--- Configures neo-tree. Called when the plugin loads.
function M.setup()
    require('neo-tree').setup({
        sources = { 'git_status' },
        default_source = 'git_status',
        -- nvim-tree is the file explorer, so it keeps handling folders.
        filesystem = { hijack_netrw_behavior = 'disabled' },
        git_status = {
            before_render = keep_folds,
            window = {
                position = 'left',
                mappings = { ['<cr>'] = M.open_diff },
            },
        },
    })

    -- neo-tree only notices changes made in Neovim's own buffers, not an
    -- agent's, so reload whenever the user is likely to look at the panel.
    local group = vim.api.nvim_create_augroup('ChangesPanelRefresh', { clear = true })
    vim.api.nvim_create_autocmd({ 'TermLeave', 'FocusGained' }, { group = group, callback = M.refresh })
    vim.api.nvim_create_autocmd('WinEnter', {
        group = group,
        callback = function()
            if vim.bo.filetype == 'neo-tree' then M.refresh() end
        end,
    })
end

return M
