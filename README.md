# dotfiles

## Neovim

The config is in `configs/.config/nvim`. To link it to where Neovim looks for it:

```sh
cd scripts && npx yarn install && cd ..
node scripts/setup_neovim.js --dry-run # shows what would change
node scripts/setup_neovim.js
```

The leader key is the space bar.

### Agents

| Claude Code | OpenCode | Action |
|---|---|---|
| `<leader>tcc` | `<leader>too` | Show or hide |
| `<leader>tcf` | `<leader>tof` | Focus |
| `<leader>tcC` | `<leader>toC` | Continue the last session |
| `<leader>tcb` | `<leader>tob` | Add the current file |
| `<leader>tcs` | `<leader>tos` | Send the selection (visual mode) |
| `<leader>tcr` | | Resume a conversation |
| `<leader>tcm` | | Select the model |
| `<leader>tcy` / `<leader>tcn` | | Accept / deny a diff |

Files and selections go into OpenCode's prompt without being submitted. Review
its edits in the changes panel.

### Changes panel

`<leader>tvt` shows or hides the changed files of the current repository.

| Key | Action |
|---|---|
| `<CR>` | Compare the file with the last commit, or fold a folder |
| `ga` / `gu` | Stage / unstage |
| `gr` | Revert a tracked file |
| `d` | Delete a file, such as a new one |
| `R` | Refresh |
| `?` | Show all keys |

The panel refreshes when you enter it, leave a terminal, or return to Neovim.
Press `q` in the left side of a diff to close it.

### Tests

From `configs/.config/nvim`:

```sh
nvim --headless --noplugin -u tests/minimal_init.lua \
  -c "PlenaryBustedDirectory tests/ { minimal_init = 'tests/minimal_init.lua' }"
```
