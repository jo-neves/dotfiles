function SyntaxSetup()
    return {
        {
            -- https://github.com/nvim-treesitter/nvim-treesitter
            'nvim-treesitter/nvim-treesitter',
            -- `main` dropped the `nvim-treesitter.configs` module used below.
            branch = 'master',
            lazy = true,
            event = "BufEnter",
            build = function()
                require('nvim-treesitter.install').update()
            end,
            init = function()
                require('nvim-treesitter.configs').setup({
                    auto_install = true,
                    highlight = {
                        enable = true,
                    },
                })

                vim.opt.foldmethod = "expr"
                vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"

                -- Open file unfolded.
                vim.opt.foldlevel = 99
            end,
        },

        {
            -- https://github.com/HiPhish/rainbow-delimiters.nvim
            'HiPhish/rainbow-delimiters.nvim',
            dependencies = { 'nvim-treesitter/nvim-treesitter' },
            lazy = true,
            -- BufEnter races nvim-treesitter's own parser attachment for the
            -- current buffer (attempt to index local 'parser' (a nil value)).
            -- VeryLazy defers until after startup settles, by which point the
            -- initial buffer's parser is already attached.
            event = "VeryLazy",
            init = function()
                -- Only attach to real file buffers. Scratch/floating buffers
                -- (nvim-cmp docs/signature popups, nvim-tree, telescope, ...)
                -- get a FileType event too but never get a treesitter parser
                -- attached, causing "attempt to index local 'parser' (a nil
                -- value)" if rainbow-delimiters tries to attach to them.
                vim.g.rainbow_delimiters = {
                    condition = function(bufnr)
                        return vim.bo[bufnr].buftype == ''
                    end,
                }
            end,
        },

    }
end
