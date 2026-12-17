-- Agent-first tooling: Claude Code in a terminal split, review of its
-- changes, formatting/linting that matches what you'd get typing by hand,
-- and session restore.
function AgentSetup()
    return {
        {
            -- https://github.com/coder/claudecode.nvim
            -- Connects the Claude Code CLI to Neovim: it shares the current
            -- selection/file/diagnostics and opens proposed edits as native
            -- Neovim diffs to accept or reject.
            'coder/claudecode.nvim',
            lazy = true,
            cmd = {
                'ClaudeCode', 'ClaudeCodeFocus', 'ClaudeCodeSend', 'ClaudeCodeAdd',
                'ClaudeCodeTreeAdd', 'ClaudeCodeSelectModel', 'ClaudeCodeStatus',
                'ClaudeCodeDiffAccept', 'ClaudeCodeDiffDeny',
            },
            opts = {
                terminal = {
                    -- `native` needs no extra plugin (snacks.nvim).
                    provider = 'native',
                    split_side = 'right',
                    split_width_percentage = 0.40,
                },
                diff_opts = {
                    layout = 'vertical',
                    open_in_new_tab = false,
                },
            },
        },

        {
            -- https://github.com/sindrets/diffview.nvim
            'sindrets/diffview.nvim',
            lazy = true,
            cmd = { 'DiffviewOpen', 'DiffviewClose', 'DiffviewFileHistory', 'DiffviewToggleFiles' },
            opts = {},
        },

        {
            -- https://github.com/nvim-neo-tree/neo-tree.nvim
            -- Only its git view is used: nvim-tree stays the file explorer.
            'nvim-neo-tree/neo-tree.nvim',
            branch = 'v3.x',
            lazy = true,
            cmd = 'Neotree',
            dependencies = {
                'nvim-lua/plenary.nvim',
                'MunifTanjim/nui.nvim',
                'nvim-tree/nvim-web-devicons',
            },
            config = function()
                require('changes_panel').setup()
            end,
        },

        {
            -- https://github.com/stevearc/conform.nvim
            'stevearc/conform.nvim',
            lazy = true,
            event = 'BufWritePre',
            cmd = { 'ConformInfo' },
            config = function()
                require('conform').setup({
                    formatters_by_ft = {
                        lua = { 'stylua' },
                    },
                    -- Only filetypes with a configured formatter are handled here;
                    -- everything else keeps formatting through its language server.
                    format_on_save = { lsp_format = 'never', timeout_ms = 1000 },
                })
            end,
        },

        {
            -- https://github.com/mfussenegger/nvim-lint
            'mfussenegger/nvim-lint',
            lazy = true,
            event = { 'BufReadPost', 'BufNewFile' },
            config = function()
                local lint = require('lint')

                lint.linters_by_ft = {
                    python = { 'ruff' },
                    sh = { 'shellcheck' },
                    bash = { 'shellcheck' },
                    javascript = { 'eslint_d' },
                    typescript = { 'eslint_d' },
                }

                -- Only run linters that are installed so a missing tool never errors on save.
                local function run()
                    local names = vim.tbl_filter(function(name)
                        local linter = lint.linters[name]
                        local cmd = type(linter) == 'table' and linter.cmd or nil
                        if type(cmd) == 'function' then cmd = cmd() end
                        return type(cmd) == 'string' and vim.fn.executable(cmd) == 1
                    end, lint.linters_by_ft[vim.bo.filetype] or {})

                    if #names > 0 then lint.try_lint(names) end
                end

                vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost', 'InsertLeave' }, {
                    group = vim.api.nvim_create_augroup('NvimLint', { clear = true }),
                    callback = run,
                })
                run()
            end,
        },

        {
            -- https://github.com/folke/persistence.nvim
            'folke/persistence.nvim',
            lazy = true,
            event = 'BufReadPre',
            opts = {},
        },
    }
end
