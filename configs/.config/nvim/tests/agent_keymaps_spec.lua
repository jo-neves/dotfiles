describe('agent keymaps', function()
    it('moves the Claude Code menu to <leader>tc', function()
        require('keymap_menu_setup.agent_keymaps')
        SetupGlobalAgentKeymaps()

        for _, key in ipairs({ 'c', 'f', 'r', 'C', 'm', 'b', 'y', 'n' }) do
            assert.are_not.equal('', vim.fn.maparg('<leader>tc' .. key, 'n'))
            assert.are.equal('', vim.fn.maparg('<leader>ta' .. key, 'n'))
        end
        assert.are_not.equal('', vim.fn.maparg('<leader>tcs', 'v'))
        assert.are.equal('', vim.fn.maparg('<leader>tas', 'v'))
    end)
end)
