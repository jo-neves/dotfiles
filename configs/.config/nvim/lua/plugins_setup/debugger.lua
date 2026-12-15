function DebuggerSetup()
    return {
        {
            -- https://github.com/mfussenegger/nvim-dap
            'mfussenegger/nvim-dap',
            lazy = true,
            ft = { 'cs', 'rust', 'javascript', 'typescript', 'python' },
            config = function()
                local dap = require("dap")

                -- C# (https://github.com/Samsung/netcoredbg)
                dap.adapters.coreclr = {
                    type = 'executable',
                    command = 'netcoredbg',
                    args = { '--interpreter=vscode' },
                }
                dap.configurations.cs = {
                    {
                        type = "coreclr",
                        name = "Launch",
                        request = "launch",
                        program = function()
                            return vim.fn.input('Path to dll: ', vim.fn.getcwd() .. '/bin/Debug/', 'file')
                        end,
                    },
                }

                -- Rust (https://github.com/vadimcn/codelldb)
                dap.adapters.codelldb = {
                    type = 'server',
                    port = "${port}",
                    executable = {
                        command = vim.fn.exepath('codelldb'),
                        args = { "--port", "${port}" },
                    },
                }
                dap.configurations.rust = {
                    {
                        type = "codelldb",
                        name = "Launch",
                        request = "launch",
                        program = function()
                            return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/target/debug/', 'file')
                        end,
                        cwd = '${workspaceFolder}',
                        stopOnEntry = false,
                    },
                }

                -- JS/TS (https://github.com/microsoft/vscode-js-debug, installed by mason as js-debug-adapter)
                dap.adapters["pwa-node"] = {
                    type = 'server',
                    host = 'localhost',
                    port = "${port}",
                    executable = {
                        command = 'node',
                        args = { vim.fn.exepath('js-debug-adapter'), "${port}" },
                    },
                }
                for _, language in ipairs({ 'javascript', 'typescript' }) do
                    dap.configurations[language] = {
                        {
                            type = "pwa-node",
                            request = "launch",
                            name = "Launch file",
                            program = "${file}",
                            cwd = "${workspaceFolder}",
                        },
                    }
                end

                -- Python (https://github.com/microsoft/debugpy, installed by mason into its own venv)
                dap.adapters.python = {
                    type = 'executable',
                    command = vim.fn.stdpath('data') .. '/mason/packages/debugpy/venv/bin/python',
                    args = { '-m', 'debugpy.adapter' },
                }
                dap.configurations.python = {
                    {
                        type = "python",
                        request = "launch",
                        name = "Launch file",
                        program = "${file}",
                        pythonPath = function() return vim.fn.exepath('python3') end,
                    },
                }

                RegisterWhichKeyGroup('d', 'Debugger')

                Keymap('n', '<F5>', function() dap.continue() end, DefaultKeymapOpts('Continue'))
                Keymap('n', '<leader>dc', function() dap.continue() end, DefaultKeymapOpts('Continue'))
                Keymap('n', '<F10>', function() dap.step_over() end, DefaultKeymapOpts('Step Over'))
                Keymap('n', '<leader>do', function() dap.step_over() end, DefaultKeymapOpts('Step Over'))
                Keymap('n', '<F11>', function() dap.step_into() end, DefaultKeymapOpts('Step Into'))
                Keymap('n', '<leader>di', function() dap.step_into() end, DefaultKeymapOpts('Step Into'))
                Keymap('n', '<F12>', function() dap.step_out() end, DefaultKeymapOpts('Step Out'))
                Keymap('n', '<leader>dq', function() dap.step_out() end, DefaultKeymapOpts('Step Out'))

                Keymap('n', '<leader>db', function() dap.toggle_breakpoint() end, DefaultKeymapOpts('Toggle Breakpoint'))
                Keymap('n', '<leader>dB', function() dap.set_breakpoint() end, DefaultKeymapOpts('Set Breakpoint'))

                Keymap('n', '<leader>dr', function() dap.repl.open() end, DefaultKeymapOpts('Open REPL'))
            end
        },

        {
            -- https://github.com/rcarriga/nvim-dap-ui
            'rcarriga/nvim-dap-ui',
            dependencies = { 'mfussenegger/nvim-dap', 'nvim-neotest/nvim-nio', 'folke/lazydev.nvim' },
            lazy = true,
            config = function()
                local dap, dapui = require("dap"), require("dapui")
                dapui.setup()

                dap.listeners.before.attach.dapui_config = function()
                    dapui.open()
                end
                dap.listeners.before.launch.dapui_config = function()
                    dapui.open()
                end
                dap.listeners.before.event_terminated.dapui_config = function()
                    dapui.close()
                end
                dap.listeners.before.event_exited.dapui_config = function()
                    dapui.close()
                end

                require("lazydev").setup({
                    library = { { path = "nvim-dap-ui", words = { "dapui" } } },
                })

                Keymap('n', '<leader>dO', function() dapui.open() end, DefaultKeymapOpts('Open'))
                Keymap('n', '<leader>dC', function() dapui.close() end, DefaultKeymapOpts('Close'))
                Keymap('n', '<leader>dt', function() dapui.toggle() end, DefaultKeymapOpts('Toggle'))
            end
        },

        {
            "jay-babu/mason-nvim-dap.nvim",
            lazy = true,
            config = function()
                require("mason-nvim-dap").setup({
                    ensure_installed = { "netcoredbg", "codelldb", "js-debug-adapter", "debugpy" },
                    automatic_installation = true,
                })
            end
        },

        {
            -- https://github.com/theHamsta/nvim-dap-virtual-text
            'theHamsta/nvim-dap-virtual-text',
            dependencies = { 'mfussenegger/nvim-dap', 'nvim-treesitter/nvim-treesitter' },
            lazy = true,
            config = function()
                require("nvim-dap-virtual-text").setup()
            end
        }
    }
end
