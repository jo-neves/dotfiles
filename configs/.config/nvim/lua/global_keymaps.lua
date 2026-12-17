require('helpers')

require('keymap_menu_setup.file_keymaps')
require('keymap_menu_setup.edit_keymaps')
require('keymap_menu_setup.code_edit_keymaps')
require('keymap_menu_setup.tools_keymaps')
require('keymap_menu_setup.neovim_keymaps')
require('keymap_menu_setup.go_keymaps')
require('keymap_menu_setup.useless_keymaps')
require('keymap_menu_setup.agent_keymaps')

RunNVimCmd("let mapleader = ' '")
RunNVimCmd("let maplocalleader = ' '")

-- These use RegisterWhichKeyGroup, which requires("which-key") -- that only
-- resolves once lazy.nvim has registered plugin modules, so this must be
-- called after plugins_setup (which bootstraps lazy.nvim) has run, not here.
function SetupGlobalKeymaps()
    SetupGlobalFileKaymaps();
    SetupGlobalGoKeymaps();
    SetupGlobalEditKeymaps();
    SetupGlobalCodeEditKeymaps()
    SetupGlobalToolsKeymaps();
    SetupGlobalNvimKeymaps();
    SetupGlobalUselessKeymaps();
    SetupGlobalAgentKeymaps();
    SetupGlobalOpenCodeKeymaps();
    SetupGlobalVcsKeymaps();
    SetupGlobalSessionKeymaps();
end
