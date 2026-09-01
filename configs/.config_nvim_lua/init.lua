require('helpers')

-- Must come first: plugin `config` functions (loaded by plugins_setup, some
-- of which run synchronously at startup for `ft`/`event`-matching buffers)
-- call the per-plugin Setup*Keymaps globals this defines, and sets mapleader.
require('global_keymaps')

-- Bootstraps lazy.nvim and loads/configures all plugins, including which-key.
require('plugins_setup')

-- Needs which-key (registered above) to already be resolvable via require().
SetupGlobalKeymaps()

vim.cmd([[
  augroup lazy_user_config
    autocmd!
    autocmd BufWritePost ./plugins_setup/init.lua source <afile> | LazySync
  augroup end
]])

-- Links:
---- https://neovim.io/doc/user/lua-guide.html#:~:text=This%20should%20be%20placed%20in,vim%20and%20Vimscript%20in%20init.
