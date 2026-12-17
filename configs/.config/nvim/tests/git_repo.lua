-- Throwaway git repositories for the specs.
local M = {}

--- Creates a repository with one commit holding `files` (name -> content).
---
---@param files table<string, string>
---@return table
function M.create(files)
    local root = vim.uv.fs_realpath(vim.fn.tempname():match('(.*)/')) .. '/repo-' .. vim.uv.hrtime()
    local repo = {}

    function repo.path(name) return root .. '/' .. name end

    function repo.git(...)
        local result = vim.system({ 'git', '-C', root, ... }, { text = true }):wait()
        assert(result.code == 0, result.stderr)
    end

    function repo.write(name, content)
        vim.fn.mkdir(vim.fs.dirname(repo.path(name)), 'p')
        local file = assert(io.open(repo.path(name), 'wb'))
        file:write(content)
        file:close()
    end

    function repo.commit()
        repo.git('-c', 'user.name=test', '-c', 'user.email=test@example.com', '-c', 'commit.gpgsign=false',
            'commit', '-qm', 'test')
    end

    function repo.destroy() vim.fn.delete(root, 'rf') end

    vim.fn.mkdir(root, 'p')
    repo.git('init', '-q')
    for name, content in pairs(files) do repo.write(name, content) end
    repo.git('add', '.')
    repo.commit()

    return repo
end

return M
