<p align="center"> <img src="https://github.com/nvim-mini/assets/blob/main/logo-3/logo-mini-module-tabline.svg?raw=true" alt="mini.tabline" style="max-width:100%;border:solid 2px"/> </p>

### Minimal and fast tabline showing listed buffers

See more details in [Features](#features) and [Documentation](doc/mini-tabline.txt).

---

⦿ This is a part of [mini.nvim](https://nvim-mini.org/mini.nvim) library. Please use [this link](https://nvim-mini.org/mini.nvim/readmes/mini-tabline) if you want to mention this module.

⦿ All contributions (issues, pull requests, discussions, etc.) are done inside of 'mini.nvim'.

⦿ See [whole library documentation](https://nvim-mini.org/mini.nvim/doc/mini-nvim) to learn about general design principles, disable/configuration recipes, and more.

⦿ See [MiniMax](https://nvim-mini.org/MiniMax) for a full config example that uses this module.

---

If you want to help this project grow but don't know where to start, check out [contributing guides of 'mini.nvim'](https://nvim-mini.org/mini.nvim/CONTRIBUTING) or leave a Github star for 'mini.nvim' project and/or any its standalone Git repositories.

## Demo

<!-- Demo source: https://github.com/nvim-mini/assets/blob/main/demo/demo-tabline.mp4 -->
https://user-images.githubusercontent.com/24854248/173045373-f5bdea82-fe3e-4488-8c9a-ebba062a373c.mp4

## Features

- Buffers are listed in the order they were added to buffer list. Order can be changed with `MiniTabline.move_current_tab()`.
- Navigation by tab position, shown before each label (see [Buffer navigation](#buffer-navigation)).
- Different highlight groups for "states" of buffer affecting 'buffer tabs'.
- Buffer names are made unique by extending paths to files or appending unique identifier to buffers without name.
- Current buffer is displayed "optimally centered" (in center of screen while maximizing the total number of buffers shown) when there are many buffers open.
- 'Buffer tabs' are clickable if Neovim allows it. Clicking a tab works like `goto_tab()`, so it uses the same window.
- Extra information section in case of multiple Neovim tabpages.
- Icons are colored with their own highlight group (requires Neovim>=0.12).
- Truncation symbols which show if there are tabs to the left and/or right. Exact characters are taken from 'listchars' option (`precedes` and `extends` fields) and are shown only if 'list' option is enabled.
- Optional diagnostic and git change counts after the label (`show_diagnostics` and `show_git_changes`), colored with their own highlight groups (requires Neovim>=0.12).
- Optional caps around the current tab (`current_caps`), for example rounded Nerd Font caps.

## Dependencies

For full experience needs (still works without any of suggestions):

- Enabled ['mini.icons'](https://nvim-mini.org/mini.nvim/readmes/mini-icons) module to show icons near file names. Can fall back to using [nvim-tree/nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons) plugin.
- Enabled ['mini.diff'](https://nvim-mini.org/mini.nvim/readmes/mini-diff) module to show git change counts. Can fall back to using [lewis6991/gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) plugin.

## Installation

This plugin can be installed as part of 'mini.nvim' library (**recommended**) or as a standalone Git repository.

There are two branches to install from:

- `main` (default, **recommended**) will have latest development version of plugin. All changes since last stable release should be perceived as being in beta testing phase (meaning they already passed alpha-testing and are moderately settled).
- `stable` will be updated only upon releases with code tested during public beta-testing phase in `main` branch.

Here are code snippets for some common installation methods (use only one):

<details>
<summary><b>(Recommended)</b> With <a href="https://neovim.io/doc/user/helptag.html?tag=vim.pack">vim.pack</a> (on Neovim 0.12 and newer)</summary>

**Full library**

Follow ['mini.nvim' installation](https://nvim-mini.org/mini.nvim#installation).

**Standalone plugin**

Main branch:

```lua
vim.pack.add({ 'https://github.com/nvim-mini/mini.tabline' })
```

Stable branch:

```lua
vim.pack.add({
  { src = 'https://github.com/nvim-mini/mini.tabline', version = 'stable' },
})
```

</details>

<details>
<summary>With <a href="https://nvim-mini.org/mini.nvim/readmes/mini-deps">mini.deps</a> (before Neovim 0.12)</summary>

**Full library**

Follow [recommended 'mini.deps' installation](https://nvim-mini.org/mini.nvim/readmes/mini-deps#installation).

**Standalone plugin**:

Main branch:

```lua
add('nvim-mini/mini.tabline')
```

Stable branch:

```lua
add({ source = 'nvim-mini/mini.tabline', checkout = 'stable' })
```

</details>

<details>
<summary>With <a href="https://github.com/folke/lazy.nvim">folke/lazy.nvim</a></summary>

**Full library**

Follow ['mini.nvim' installation](https://nvim-mini.org/mini.nvim#installation).

**Standalone plugin**

Main branch:

```lua
{ 'nvim-mini/mini.tabline', version = false },
```

Stable branch:

```lua
{ 'nvim-mini/mini.tabline', version = '*' },
```

</details>

**Important**: don't forget to call `require('mini.tabline').setup()` to enable its functionality.

**Note**: if you are on Windows, there might be problems with too long file paths (like `error: unable to create file <some file name>: Filename too long`). Try doing one of the following:

- Enable corresponding git global config value: `git config --system core.longpaths true`. Then try to reinstall.
- Install plugin in other place with shorter path.

## Default config

```lua
-- No need to copy this inside `setup()`. Will be used automatically.
{
  -- Whether to show file icons (requires 'mini.icons')
  show_icons = true,

  -- Function which formats the tab label
  -- By default surrounds with space and possibly prepends with icon
  format = nil,

  -- Where to show tabpage section in case of multiple vim tabpages.
  -- One of 'left', 'right', 'none'.
  tabpage_section = 'left',

  -- Label for unnamed buffers (scratch and quickfix buffers have own labels)
  unnamed_buffer_name = '*',

  -- String added after every tab label
  separator = '',

  -- Whether to show tab position (as used by `goto_tab()`) before its label
  show_position = true,

  -- Whether to show diagnostic counts after the label
  show_diagnostics = false,

  -- Whether to show git change counts after the label
  -- (requires 'mini.diff' or 'gitsigns.nvim')
  show_git_changes = false,

  -- Strings around the current tab (like Nerd Font U+E0B6 and U+E0B4 for
  -- rounded caps, see |MiniTabline.config|)
  current_caps = { left = '', right = '' },
}
```

## Buffer navigation

Tabs can be reordered and navigated by their position in the tabline:

```lua
local tabline = require('mini.tabline')
vim.keymap.set('n', '<Tab>', tabline.goto_next_tab, { desc = 'Next tab' })
vim.keymap.set('n', '<S-Tab>', tabline.goto_previous_tab, { desc = 'Previous tab' })
vim.keymap.set('n', '<M-l>', function() tabline.move_current_tab(1) end, { desc = 'Move tab right' })
vim.keymap.set('n', '<M-h>', function() tabline.move_current_tab(-1) end, { desc = 'Move tab left' })
for i = 1, 9 do
  vim.keymap.set('n', '<Leader>' .. i, function() tabline.goto_tab(i) end, { desc = 'Go to tab ' .. i })
end
```

## Similar plugins

- [akinsho/bufferline.nvim](https://github.com/akinsho/bufferline.nvim)
- [romgrk/barbar.nvim](https://github.com/romgrk/barbar.nvim)
- [ap/vim-buftabline](https://github.com/ap/vim-buftabline)
