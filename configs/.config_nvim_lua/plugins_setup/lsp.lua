require('helpers')
require('plugins_setup.lsp_attach')

function LspSetup()
    return {
        {
            -- https://github.com/hrsh7th/nvim-cmp
            "hrsh7th/cmp-nvim-lsp",
            lazy = true,
            event = 'BufEnter',
            config = function()
            end,
        },

        {
            -- https://github.com/
            "hrsh7th/cmp-buffer",
            lazy = true,
            event = 'BufEnter',
            config = function()
            end,
        },

        {
            -- https://github.com/
            "hrsh7th/cmp-path",
            lazy = true,
            event = 'BufEnter',
            config = function()
            end,
        },

        {
            -- https://github.com/
            "hrsh7th/cmp-cmdline",
            lazy = true,
            event = 'BufEnter',
            config = function()
            end,
        },

        {
            -- https://github.com/
            "saadparwaiz1/cmp_luasnip",
            lazy = true,
            event = 'BufEnter',
            config = function()
            end,
        },

        {
            -- https://github.com/j-hui/fidget.nvim
            "j-hui/fidget.nvim",
            lazy = true,
            event = 'BufEnter',
            config = function()
                require("fidget").setup({})
            end,
        },

        {
            -- https://github.com/SmiteshP/nvim-navic
            "SmiteshP/nvim-navic",
            lazy = true,
            event = 'BufEnter',
            dependencies = "neovim/nvim-lspconfig"
        },

        {
            -- https://github.com/nvimtools/none-ls.nvim
            "nvimtools/none-ls.nvim",
            dependencies = { "nvim-lua/plenary.nvim" },
            lazy = true,
            event = 'BufEnter',
            config = function()
                local null_ls = require("null-ls")
                null_ls.setup({
                    sources = {
                        null_ls.builtins.formatting.stylua,
                    },
                })
            end,
        },

        {
            -- https://github.com/neovim/nvim-lspconfig
            'neovim/nvim-lspconfig',
            lazy = true,
            event = "BufEnter",
            config = function()
                SetupLspKeymaps();
            end
        },

        {
            -- https://github.com/williamboman/mason.nvim
            "williamboman/mason.nvim",
            lazy = true,
            event = 'VimEnter',
            config = function()
                require("mason").setup()

                SetupMasonKeymaps();
            end,
        },

        {
            "williamboman/mason-lspconfig.nvim",
            after = 'nvim-lspconfig',
            lazy = true,
            event = "BufEnter",
            config = function()
                -- TODO: Setup https://github.com/SmiteshP/nvim-navbuddy
                require("mason-lspconfig").setup()

                local cmp_lsp = require("cmp_nvim_lsp")
                local capabilities = vim.tbl_deep_extend(
                    "force",
                    {},
                    vim.lsp.protocol.make_client_capabilities(),
                    cmp_lsp.default_capabilities())

                -- Applies to every server enabled below (mason-lspconfig's
                -- `automatic_enable` calls `vim.lsp.enable()` for each installed one).
                vim.lsp.config('*', { capabilities = capabilities })

                vim.api.nvim_create_autocmd("LspAttach", {
                    group = vim.api.nvim_create_augroup("LspAttach", { clear = true }),
                    callback = function(args)
                        OnLspAttach(vim.lsp.get_client_by_id(args.data.client_id), args.buf)
                    end,
                            { name = 'path' },
                })

                vim.diagnostic.config({
                    update_in_insert = true,
                    float = {
                        focusable = false,
                        style = "minimal",
                        border = "rounded",
                        source = "always",
                        header = "",
                        prefix = "",
                    },
                })

                SetupDiagnosticKeymaps()
            end,
        },

        {
            -- https://github.com/hrsh7th/nvim-cmp
            "hrsh7th/nvim-cmp",
            lazy = true,
            event = 'BufEnter',
            config = function()
                local cmp = require('cmp')
                local cmp_select = { behavior = cmp.SelectBehavior.Select }

                cmp.setup({
                    sources = cmp.config.sources({
                            { name = 'nvim_lsp' },
                            { name = 'luasnip' },
                        },
                        {
                            { name = 'buffer' },
                        }),
                    snippet = {
                        expand = function(args)
                            require('luasnip').lsp_expand(args.body) -- For `luasnip` users.
                        end,
                    },
                    mapping = cmp.mapping.preset.insert({
                        ['<C-j>'] = cmp.mapping.select_next_item(cmp_select),
                        ['<tab>'] = cmp.mapping.select_next_item(cmp_select),
                        ['<C-k>'] = cmp.mapping.select_prev_item(cmp_select),
                        ['<S-tab>'] = cmp.mapping.select_prev_item(cmp_select),
                        ['<CR>'] = cmp.mapping.confirm({ select = true }),
                        ["<C-space>"] = cmp.mapping.complete(),
                    }),
                })
            end,
        },

        {
            -- https://github.com/RRethy/vim-illuminate
            'RRethy/vim-illuminate',
            lazy = true,
            event = "BufEnter",
            config = function()
            end,
        },

        {
            -- https://github.com/weilbith/nvim-code-action-menu
            'weilbith/nvim-code-action-menu',
            lazy = true,
            event = "InsertEnter",
            config = function()
                SetupCodeActionKeymaps();
            end,
        },

        {
            -- https://github.com/kosayoda/nvim-lightbulb
            'kosayoda/nvim-lightbulb',
            dependencies = 'antoinemadec/FixCursorHold.nvim',
            lazy = true,
            event = "BufReadPre",
            config = function()
                require('nvim-lightbulb').setup({
                    autocmd = {
                        enabled = true
                    }
                })
            end,
        },

        {
            'folke/trouble.nvim',
            lazy = true,
            event = "BufEnter",
            config = function()
                local trouble = require("trouble")
                trouble.setup()

                SetupTroubleKeymaps()
            end,
        },
    }
end
