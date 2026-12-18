--- *mini.tabline* Tabline
---
--- MIT License Copyright (c) 2021 Evgeni Chasnovski

--- Key idea: show all listed buffers in readable way with minimal total width.
---
--- Features:
--- - Buffers are listed in the order they were added to buffer list. Order can
---   be changed with |MiniTabline.move_current_tab()|.
---
--- - Different highlight groups for "states" of buffer affecting "buffer tabs".
---
--- - Buffer names are made unique by extending paths to files or appending
---   unique identifier to buffers without name.
---
--- - Current buffer is displayed "optimally centered" (in center of screen
---   while maximizing the total number of buffers shown) when there are many
---   buffers open.
---
--- - "Buffer tabs" are clickable if Neovim allows it. Clicking a tab works like
---   |MiniTabline.goto_tab()|, so it uses the same window.
---
--- - Extra information section in case of multiple Neovim tabpages.
---
--- - Icons from |MiniTabline.default_format()| are colored with their own
---   highlight group (requires Neovim>=0.12).
---
--- - Truncation symbols which show if there are tabs to the left and/or right.
---   Exact characters are taken from |'listchars'| global value (`precedes` and
---   `extends` fields) and are shown only if |'list'| option is enabled.
---
--- - Optional diagnostic and git change counts after the label (see
---   `show_diagnostics` and `show_git_changes` in |MiniTabline.config|).
---   They are colored with their own highlight groups (requires Neovim>=0.12).
---
--- # Dependencies ~
---
--- Suggested dependencies (provide extra functionality, will work without them):
---
--- - Enabled |mini.icons| module to show icons near file names.
---   Falls back to [nvim-tree/nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons)
---   or shows nothing.
---
--- - Enabled |mini.diff| module to show git change counts.
---   Falls back to [lewis6991/gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim)
---   or shows nothing.
---
--- # Setup ~
---
--- This module needs a setup with `require('mini.tabline').setup({})`
--- (replace `{}` with your `config` table). It will create global Lua table
--- `MiniTabline` which you can use for scripting or manually (with
--- `:lua MiniTabline.*`).
---
--- See |MiniTabline.config| for `config` structure and default values.
---
--- You can override runtime config settings locally to buffer inside
--- `vim.b.minitabline_config` which should have same structure as
--- `MiniTabline.config`. See |mini.nvim-buffer-local-config| for more details.
---
--- # Suggested option values ~
---
--- Some options are set automatically by |MiniTabline.setup()|:
--- - |'showtabline'| is set to 2 to always show tabline.
---
--- # Highlight groups ~
--- *MiniTabline-hl-groups*
---
--- - `MiniTablineCurrent` - buffer is current (has cursor in it).
--- - `MiniTablineVisible` - buffer is visible (displayed in some window).
--- - `MiniTablineHidden` - buffer is hidden (not displayed).
--- - `MiniTablineModifiedCurrent` - buffer is modified and current.
--- - `MiniTablineModifiedVisible` - buffer is modified and visible.
--- - `MiniTablineModifiedHidden` - buffer is modified and hidden.
--- - `MiniTablineFill` - unused right space of tabline.
--- - `MiniTablineTabpagesection` - section with tabpage information.
--- - `MiniTablineTrunc` - truncation symbols indicating more left/right tabs.
--- - `MiniTablineDiagnosticError` - count of error diagnostics.
--- - `MiniTablineDiagnosticWarn` - count of warning diagnostics.
--- - `MiniTablineDiagnosticInfo` - count of info diagnostics.
--- - `MiniTablineDiagnosticHint` - count of hint diagnostics.
--- - `MiniTablineGitAdd` - count of added lines.
--- - `MiniTablineGitChange` - count of changed lines.
--- - `MiniTablineGitDelete` - count of deleted lines.
--- - `MiniTablineCurrentCap` - caps of current tab (see `current_caps` in
---   |MiniTabline.config|).
--- - `MiniTablineModifiedCurrentCap` - caps of current tab if it is modified.
---
--- Cap groups are computed (not linked): foreground is the background of
--- `MiniTablineCurrent` (or `MiniTablineModifiedCurrent`) and background is
--- the background of `MiniTablineFill`. They are recomputed after setup and on
--- |ColorScheme|, so change those groups instead.
---
--- To change any highlight group, set it directly with |nvim_set_hl()|.
---
--- # Disabling ~
---
--- To disable (show empty tabline), set `vim.g.minitabline_disable` (globally) or
--- `vim.b.minitabline_disable` (for a buffer) to `true`. Considering high number
--- of different scenarios and customization intentions, writing exact rules
--- for disabling module's functionality is left to user. See
--- |mini.nvim-disabling-recipes| for common recipes.
---@tag MiniTabline

-- Module definition ==========================================================
local MiniTabline = {}
local H = {}

--- Module setup
---
---@param config table|nil Module config table. See |MiniTabline.config|.
---
---@usage >lua
---   require('mini.tabline').setup() -- use default config
---   -- OR
---   require('mini.tabline').setup({}) -- replace {} with your config table
--- <
MiniTabline.setup = function(config)
  -- Export module
  _G.MiniTabline = MiniTabline

  -- Setup config
  config = H.setup_config(config)

  -- Apply config
  H.apply_config(config)

  -- Define behavior
  H.create_autocommands()

  -- Create default highlighting
  H.create_default_hl()

  -- Function to make tabs clickable. Works like `goto_tab()`, so that it uses
  -- the same window. Uses buffer id (not position) as tab order might have
  -- changed since the tabline was drawn.
  vim.api.nvim_exec2(
    [[function! MiniTablineSwitchBuffer(buf_id, clicks, button, mod)
        call v:lua.MiniTabline._switch_buffer(a:buf_id)
      endfunction]],
    {}
  )
end

--- Defaults ~
---@eval return MiniDoc.afterlines_to_code(MiniDoc.current.eval_section)
---@text # Format ~
---
--- `config.format` is a callable that takes buffer identifier and pre-computed
--- label as arguments and returns a string with formatted label. Output will be
--- treated strictly as text (i.e. no |'statusline'| like constructs is allowed).
--- This function will be called for all displayable in tabline buffers.
--- Default: |MiniTabline.default_format()|.
---
--- # Diagnostics and git changes ~
---
--- `config.show_diagnostics` adds non-zero diagnostic counts per severity
--- (like "E2 W1"). Each count is prefixed with the sign text from
--- |vim.diagnostic.config()| (`signs.text`), or with "E", "W", "I", "H".
---
--- `config.show_git_changes` adds non-zero counts of added, changed and deleted
--- lines (like "+3 ~1 -2"), taken from |mini.diff| (`vim.b.minidiff_summary`)
--- or 'gitsigns.nvim' (`vim.b.gitsigns_status_dict`).
---
--- Both are added after the formatted label (before `config.separator`).
--- Diagnostic counts are cached until |DiagnosticChanged| and git counts are
--- read from buffer variables, so neither slows down tabline redraws. The
--- tabline is redrawn when they change.
---
--- # Current tab caps ~
---
--- `config.current_caps` adds `left` and `right` strings around the current
--- tab (including its position, before `config.separator`). They are colored
--- with `MiniTablineCurrentCap` (see |MiniTabline-hl-groups|) so that they
--- look like a rounded (or slanted, etc.) end of the current tab. Example
--- with rounded Nerd Font caps (U+E0B6 and U+E0B4): >lua
---
---   current_caps = { left = '\238\130\182', right = '\238\130\180' }
--- <
--- This looks best when other tabs have the same background as
--- `MiniTablineFill`.
---
--- Example of adding "+" suffix for modified buffers: >lua
---
---   function(buf_id, label)
---     local suffix = vim.bo[buf_id].modified and '+ ' or ''
---     return MiniTabline.default_format(buf_id, label) .. suffix
---   end
--- <
MiniTabline.config = {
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
--minidoc_afterlines_end

-- Module functionality =======================================================
--- Make string for |'tabline'|
MiniTabline.make_tabline_string = function()
  if H.is_disabled() then return '' end

  H.make_tabpage_section()
  H.list_tabs()
  H.finalize_labels()
  H.fit_width()

  return H.concat_tabs()
end

--- Move current buffer's tab
---
--- Moving past the first or last position wraps around.
---
---@param direction number Positions to move: positive - right, negative - left.
MiniTabline.move_current_tab = function(direction)
  H.check_type('direction', direction, 'number')
  if H.is_disabled() then return end
  local cur_idx = H.get_current_index()
  if cur_idx == nil then return end

  -- Wrap around by any number of positions (Lua's `%` is never negative here)
  local new_idx = (cur_idx - 1 + direction) % #H.buffer_order + 1

  local buf_id = table.remove(H.buffer_order, cur_idx)
  table.insert(H.buffer_order, new_idx, buf_id)
  vim.cmd('redrawtabline')
end

--- Go to tab at position
---
--- If current window shows a special buffer which is not in tabline (like
--- a file explorer, terminal, or help), the tab's buffer is shown in the
--- previous (or first) normal window instead: not floating and showing
--- a buffer with empty 'buftype'. Focus stays in current window.
---
---@param position number Tab position as shown in tabline (starts at 1).
MiniTabline.goto_tab = function(position)
  H.check_type('position', position, 'number')
  if H.is_disabled() then return end
  H.sync_buffer_order()
  local buf_id = H.buffer_order[position]
  if buf_id == nil then return end
  H.switch_buffer(buf_id)
end

-- Used by clickable tabs
MiniTabline._switch_buffer = function(buf_id)
  if H.is_disabled() or vim.fn.buflisted(buf_id) == 0 then return end
  H.switch_buffer(buf_id)
end

--- Go to next tab, wrapping around after the last one
---
--- If current buffer is not in tabline, next to the last current buffer that is
--- (or, if it was removed from tabline, to the buffer in the window used).
--- See |MiniTabline.goto_tab()| for which window is used.
MiniTabline.goto_next_tab = function()
  local cur_idx = H.get_reference_index()
  if cur_idx == nil then return end
  MiniTabline.goto_tab(cur_idx % #H.buffer_order + 1)
end

--- Go to previous tab, wrapping around before the first one
---
--- If current buffer is not in tabline, previous to the last current buffer that
--- is (or, if it was removed from tabline, to the buffer in the window used).
--- See |MiniTabline.goto_tab()| for which window is used.
MiniTabline.goto_previous_tab = function()
  local cur_idx = H.get_reference_index()
  if cur_idx == nil then return end
  MiniTabline.goto_tab((cur_idx - 2) % #H.buffer_order + 1)
end

--- Default tab format
---
--- Used by default as `config.format`.
--- Prepends label with padded icon based on buffer's name (if `show_icon`
--- in |MiniTabline.config| is `true`) and surrounds label with single space.
--- On Neovim>=0.12 the icon is colored with the highlight group provided by
--- |mini.icons| (or 'nvim-web-devicons').
--- Note: it is meant to be used only as part of `format` in |MiniTabline.config|.
---
---@param buf_id number Buffer identifier.
---@param label string Pre-computed label.
---
---@return string Formatted label.
MiniTabline.default_format = function(buf_id, label)
  if H.get_icon == nil then return string.format(' %s ', label) end
  return string.format(' %s %s ', H.get_icon(vim.api.nvim_buf_get_name(buf_id)), label)
end

-- Helper data ================================================================
-- Module default config
H.default_config = vim.deepcopy(MiniTabline.config)

-- Table to keep track of tabs
H.tabs = {}

-- Buffer identifiers in the order they are shown in tabline
H.buffer_order = {}

-- Keep track of initially unnamed buffers
H.unnamed_buffers_seq_ids = {}

-- Separator of file path
H.path_sep = vim.fn.has('nvim-0.13') == 1 and '/' or package.config:sub(1, 1)

-- String with tabpage prefix
H.tabpage_section = ''

-- Data about truncation characters used when there are too much tabs
H.trunc = { left = '', right = '', needs_left = false, needs_right = false }

-- Buffer number of center buffer
H.center_buf_id = nil

-- Buffers displayed in some window of current tabpage. Recomputed on every
-- redraw as it is faster than calling |bufwinnr()| for every buffer.
H.visible_bufs = {}

-- Whether 'tabline' supports `%$` (highlight group inheriting attributes)
H.can_stack_hl = vim.fn.has('nvim-0.12') == 1

-- Cache of diagnostic counts per buffer. Entry is reset on |DiagnosticChanged|.
H.diagnostic_cache = {}

-- Diagnostic severities in display order, with fallback sign and highlight group
--stylua: ignore
H.diagnostic_levels = {
  { severity = vim.diagnostic.severity.ERROR, name = 'ERROR', sign = 'E', hl = 'MiniTablineDiagnosticError' },
  { severity = vim.diagnostic.severity.WARN,  name = 'WARN',  sign = 'W', hl = 'MiniTablineDiagnosticWarn' },
  { severity = vim.diagnostic.severity.INFO,  name = 'INFO',  sign = 'I', hl = 'MiniTablineDiagnosticInfo' },
  { severity = vim.diagnostic.severity.HINT,  name = 'HINT',  sign = 'H', hl = 'MiniTablineDiagnosticHint' },
}

-- Whether 'nvim-web-devicons' can be required (`nil` if not tried yet)
H.has_devicons = nil

-- Whether a tabline redraw is already scheduled (to redraw only once when
-- many buffers are updated at the same time)
H.redraw_scheduled = false

-- Helper functionality =======================================================
-- Settings -------------------------------------------------------------------
H.setup_config = function(config)
  H.check_type('config', config, 'table', true)
  config = vim.tbl_deep_extend('force', vim.deepcopy(H.default_config), config or {})

  H.check_type('show_icons', config.show_icons, 'boolean')
  H.check_type('format', config.format, 'function', true)
  H.check_type('tabpage_section', config.tabpage_section, 'string')
  H.check_type('unnamed_buffer_name', config.unnamed_buffer_name, 'string')
  H.check_type('separator', config.separator, 'string')
  H.check_type('show_position', config.show_position, 'boolean')
  H.check_type('show_diagnostics', config.show_diagnostics, 'boolean')
  H.check_type('show_git_changes', config.show_git_changes, 'boolean')
  H.check_type('current_caps', config.current_caps, 'table')
  H.check_type('current_caps.left', config.current_caps.left, 'string')
  H.check_type('current_caps.right', config.current_caps.right, 'string')

  return config
end

H.apply_config = function(config)
  MiniTabline.config = config

  -- Make tabline always visible (essential for custom tabline)
  vim.o.showtabline = 2

  -- Cache truncation characters
  H.cache_trunc_chars()

  -- Reset icon getter (and its cache) as icon settings might have changed
  H.get_icon, H.has_devicons = nil, nil

  -- Set tabline string
  vim.o.tabline = '%!v:lua.MiniTabline.make_tabline_string()'
end

H.create_autocommands = function()
  local gr = vim.api.nvim_create_augroup('MiniTabline', {})
  vim.api.nvim_create_autocmd('ColorScheme', { group = gr, callback = H.create_default_hl, desc = 'Ensure colors' })

  local trunc_opts = { group = gr, pattern = { 'list', 'listchars' }, callback = H.cache_trunc_chars }
  trunc_opts.desc = 'Ensure truncation characters'
  vim.api.nvim_create_autocmd('OptionSet', trunc_opts)

  local on_diagnostic_changed = function(args)
    H.diagnostic_cache[args.buf] = nil
    if H.get_config().show_diagnostics then H.schedule_redraw() end
  end
  local diag_opts = { group = gr, callback = on_diagnostic_changed, desc = 'Update diagnostic counts' }
  vim.api.nvim_create_autocmd('DiagnosticChanged', diag_opts)

  local on_git_updated = function()
    if H.get_config().show_git_changes then H.schedule_redraw() end
  end
  local git_opts = { group = gr, pattern = { 'MiniDiffUpdated', 'GitSignsUpdate' }, callback = on_git_updated }
  git_opts.desc = 'Update git change counts'
  vim.api.nvim_create_autocmd('User', git_opts)

  local on_wipeout = function(args) H.diagnostic_cache[args.buf] = nil end
  vim.api.nvim_create_autocmd('BufWipeout', { group = gr, callback = on_wipeout, desc = 'Clear diagnostic cache' })

  -- Nvim redraws the tabline when the current buffer changes, but not when a buffer
  -- that no window shows is added, deleted or wiped (`:badd`, `:bdelete 3`, ...)
  local buflist_opts = { group = gr, callback = H.schedule_redraw, desc = 'Update tabs on buffer list change' }
  vim.api.nvim_create_autocmd({ 'BufAdd', 'BufDelete', 'BufWipeout' }, buflist_opts)
  -- Nor when 'buflisted' changes (like `:setlocal nobuflisted` from a plugin)
  local buflisted_opts = { group = gr, pattern = 'buflisted', callback = H.schedule_redraw }
  buflisted_opts.desc = 'Update tabs on buflisted change'
  vim.api.nvim_create_autocmd('OptionSet', buflisted_opts)
end

H.schedule_redraw = function()
  if H.redraw_scheduled then return end
  H.redraw_scheduled = true
  vim.schedule(function()
    H.redraw_scheduled = false
    vim.cmd('redrawtabline')
  end)
end

--stylua: ignore
H.create_default_hl = function()
  local set_default_hl = function(name, data)
    data.default = true
    vim.api.nvim_set_hl(0, name, data)
  end

  set_default_hl('MiniTablineCurrent', { link = 'TabLineSel' })
  set_default_hl('MiniTablineVisible', { link = 'TabLineSel' })
  set_default_hl('MiniTablineHidden',  { link = 'TabLine' })

  set_default_hl('MiniTablineModifiedCurrent', { link = 'StatusLine' })
  set_default_hl('MiniTablineModifiedVisible', { link = 'StatusLine' })
  set_default_hl('MiniTablineModifiedHidden',  { link = 'StatusLineNC' })

  set_default_hl('MiniTablineTabpagesection', { link = 'Search' })
  set_default_hl('MiniTablineFill', { link = 'Normal' })
  set_default_hl('MiniTablineTrunc', { link = 'MiniTablineHidden' })

  set_default_hl('MiniTablineDiagnosticError', { link = 'DiagnosticError' })
  set_default_hl('MiniTablineDiagnosticWarn',  { link = 'DiagnosticWarn' })
  set_default_hl('MiniTablineDiagnosticInfo',  { link = 'DiagnosticInfo' })
  set_default_hl('MiniTablineDiagnosticHint',  { link = 'DiagnosticHint' })

  set_default_hl('MiniTablineGitAdd',    { link = 'Added' })
  set_default_hl('MiniTablineGitChange', { link = 'Changed' })
  set_default_hl('MiniTablineGitDelete', { link = 'Removed' })

  -- Scheduled so that changes to source groups made later in the same
  -- startup script or by other |ColorScheme| autocommands are accounted for
  vim.schedule(H.create_cap_hl)
end

-- Cap groups make the caps look like an end of the current tab. They are not
-- set while drawing the tabline, as setting a highlight group triggers redraw.
H.create_cap_hl = function()
  local fill_bg = H.get_displayed_bg('MiniTablineFill')
  for _, name in ipairs({ 'MiniTablineCurrent', 'MiniTablineModifiedCurrent' }) do
    vim.api.nvim_set_hl(0, name .. 'Cap', { fg = H.get_displayed_bg(name), bg = fill_bg })
  end
end

-- Background color as displayed (accounts for links and 'reverse' attribute)
H.get_displayed_bg = function(name)
  local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false })
  if hl.reverse then return hl.fg or normal.fg end
  return hl.bg or normal.bg
end

H.is_disabled = function() return vim.g.minitabline_disable == true or vim.b.minitabline_disable == true end

H.get_config = function(config)
  return vim.tbl_deep_extend('force', MiniTabline.config, vim.b.minitabline_config or {}, config or {})
end

-- Work with tabpages ---------------------------------------------------------
H.make_tabpage_section = function()
  local n_tabpages = vim.fn.tabpagenr('$')
  if n_tabpages == 1 or H.get_config().tabpage_section == 'none' then
    H.tabpage_section = ''
    return
  end

  local cur_tabpagenr = vim.fn.tabpagenr()
  H.tabpage_section = string.format(' Tab %s/%s ', cur_tabpagenr, n_tabpages)
end

-- Work with tabs -------------------------------------------------------------
-- List tabs
H.list_tabs = function()
  H.visible_bufs = {}
  for _, win_id in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    H.visible_bufs[vim.api.nvim_win_get_buf(win_id)] = true
  end

  H.sync_buffer_order()
  local config = H.get_config()
  local cur_buf = vim.api.nvim_get_current_buf()
  local tabs = {}
  for i, buf_id in ipairs(H.buffer_order) do
    local tab = { buf_id = buf_id, position = i }
    tab['hl'] = H.construct_highlight(buf_id, cur_buf)
    tab['tabfunc'] = '%' .. buf_id .. '@MiniTablineSwitchBuffer@'
    tab['label'], tab['label_extender'] = H.construct_label_data(buf_id, config)

    table.insert(tabs, tab)
  end

  H.tabs = tabs
end

-- Update tab order: remove buffers which are not listed anymore and append
-- new listed buffers (in order of their identifier). Runs on every redraw, so
-- uses |buflisted()| which is much faster than `vim.bo` for many buffers.
H.sync_buffer_order = function()
  local listed, is_listed = {}, {}
  for _, buf_id in ipairs(vim.api.nvim_list_bufs()) do
    if vim.fn.buflisted(buf_id) == 1 then
      table.insert(listed, buf_id)
      is_listed[buf_id] = true
    end
  end

  local order, is_known = {}, {}
  for _, buf_id in ipairs(H.buffer_order) do
    if is_listed[buf_id] then
      table.insert(order, buf_id)
      is_known[buf_id] = true
    end
  end
  for _, buf_id in ipairs(listed) do
    if not is_known[buf_id] then table.insert(order, buf_id) end
  end

  H.buffer_order = order
end

-- Index of current buffer in tab order (`nil` if it is not listed)
H.get_current_index = function()
  H.sync_buffer_order()
  local cur_buf = vim.api.nvim_get_current_buf()
  for i, buf_id in ipairs(H.buffer_order) do
    if buf_id == cur_buf then return i end
  end
end

-- Index of current buffer in tab order or, if it is not listed (like a file
-- explorer or terminal), of the last listed buffer that was current. If that
-- one is not listed anymore (like after `:bdelete`), of the buffer shown in
-- the window which `goto_tab()` would use.
H.get_reference_index = function()
  local cur_idx = H.get_current_index()
  if cur_idx ~= nil then return cur_idx end
  local reference_bufs = { H.center_buf_id, vim.api.nvim_win_get_buf(H.get_target_win()) }
  for _, ref_buf_id in ipairs(reference_bufs) do
    for i, buf_id in ipairs(H.buffer_order) do
      if buf_id == ref_buf_id then return i end
    end
  end
end

-- Window to show a tab's buffer in: current one, unless it shows a special
-- unlisted buffer (like a file explorer list or terminal). Then the previous or
-- first normal window (not floating and with normal buffer), current if none.
H.get_target_win = function()
  local cur_win = vim.api.nvim_get_current_win()
  if vim.bo.buflisted then return cur_win end
  local is_normal = function(win)
    if win == 0 or vim.api.nvim_win_get_config(win).relative ~= '' then return false end
    return vim.bo[vim.api.nvim_win_get_buf(win)].buftype == ''
  end
  if is_normal(cur_win) then return cur_win end

  local wins = vim.api.nvim_tabpage_list_wins(0)
  table.insert(wins, 1, vim.fn.win_getid(vim.fn.winnr('#')))
  for _, win in ipairs(wins) do
    if is_normal(win) then return win end
  end
  return cur_win
end

-- Show buffer in the window from `get_target_win()`
H.switch_buffer = function(buf_id)
  vim.api.nvim_win_call(H.get_target_win(), function() vim.cmd('buffer ' .. buf_id) end)
  -- Make next/previous tab work from a buffer not in tabline
  H.center_buf_id = buf_id
end

-- Tab's highlight group
H.construct_highlight = function(buf_id, cur_buf)
  local hl_type = buf_id == cur_buf and 'Current' or (H.visible_bufs[buf_id] and 'Visible' or 'Hidden')
  if vim.api.nvim_get_option_value('modified', { buf = buf_id }) then hl_type = 'Modified' .. hl_type end

  return '%#MiniTabline' .. hl_type .. '#'
end

-- Tab's label and label extender
H.construct_label_data = function(buf_id, config)
  local label, label_extender

  local bufpath = vim.api.nvim_buf_get_name(buf_id)
  if bufpath ~= '' then
    -- Process path buffer, taking into account possible trailing slash
    label = vim.fn.fnamemodify(bufpath, ':t')
    if label == '' then label = vim.fn.fnamemodify(bufpath, ':h:t') end
    label_extender = H.make_path_extender(bufpath)
  else
    -- Process unnamed buffer
    label = H.make_unnamed_label(buf_id, config)
    label_extender = function(x) return x end
  end

  return label, label_extender
end

H.make_path_extender = function(bufpath)
  -- Add parent to current label (if possible)
  return function(label)
    -- Using `vim.pesc` prevents effect of problematic characters (like '.')
    local pattern = string.format('[^%s]+%s%s$', H.path_sep, H.path_sep, vim.pesc(label))
    return string.match(bufpath, pattern) or label
  end
end

-- Work with unnamed buffers --------------------------------------------------
-- Unnamed buffers are tracked in `H.unnamed_buffers_seq_ids` for
-- disambiguation. This table is designed to store 'sequential' buffer
-- identifier. This approach allows to have the following behavior:
-- - Create three unnamed buffers.
-- - Delete second one.
-- - Tab label for third one remains the same.
H.make_unnamed_label = function(buf_id, config)
  local buftype = vim.api.nvim_get_option_value('buftype', { buf = buf_id })
  -- Differentiate quickfix/location lists and scratch/other unnamed buffers
  local label = buftype == 'quickfix'
      -- There can be only one quickfix buffer and many location buffers
      and (vim.fn.getqflist({ qfbufnr = true }).qfbufnr == buf_id and '*quickfix*' or '*location*')
    or ((buftype == 'nofile' or buftype == 'acwrite') and '!' or config.unnamed_buffer_name)

  -- Possibly add tracking id
  local unnamed_id = H.get_unnamed_id(buf_id)
  if unnamed_id > 1 then label = string.format('%s(%d)', label, unnamed_id) end

  return label
end

H.get_unnamed_id = function(buf_id)
  -- Use existing sequential id if possible
  local seq_id = H.unnamed_buffers_seq_ids[buf_id]
  if seq_id ~= nil then return seq_id end

  -- Cache sequential id for currently unnamed buffer `buf_id`
  H.unnamed_buffers_seq_ids[buf_id] = vim.tbl_count(H.unnamed_buffers_seq_ids) + 1
  return H.unnamed_buffers_seq_ids[buf_id]
end

-- Work with labels -----------------------------------------------------------
H.finalize_labels = function()
  if #H.tabs == 0 then return end

  -- Deduplicate
  local nonunique_buf_ids = H.get_nonunique_buf_ids()
  while #nonunique_buf_ids > 0 do
    local nothing_changed = true

    -- Extend labels
    for _, buf_id in ipairs(nonunique_buf_ids) do
      local tab = H.tabs[buf_id]
      local old_label = tab.label
      tab.label = tab.label_extender(tab.label)
      if old_label ~= tab.label then nothing_changed = false end
    end

    if nothing_changed then break end

    nonunique_buf_ids = H.get_nonunique_buf_ids()
  end

  -- Format labels
  local config = H.get_config()

  -- - Ensure cached `get_icon` for `default_format` (for better performance)
  H.ensure_get_icon(config)

  -- - Apply formatting. Separator is a part of label so that it is accounted
  --   for when fitting the width.
  local format = config.format or MiniTabline.default_format
  local diagnostic_signs = config.show_diagnostics and H.get_diagnostic_signs() or nil
  local caps = config.current_caps
  local has_caps = caps.left ~= '' or caps.right ~= ''
  local cur_buf = vim.api.nvim_get_current_buf()
  local n_tabs = #H.tabs
  for i, tab in ipairs(H.tabs) do
    tab.decorations = H.make_decorations(tab.buf_id, config, diagnostic_signs)
    tab.decorations_text = H.concat_decorations(tab.decorations, function(deco) return deco.text end)
    local label = format(tab.buf_id, tab.label) .. tab.decorations_text
    if config.show_position then label = ' ' .. tab.position .. label end
    tab.caps = nil
    if has_caps and tab.buf_id == cur_buf then
      label = caps.left .. label .. caps.right
      tab.caps = caps
    end
    -- Separator only between tabs, not after the last one
    tab.has_separator = i < n_tabs
    tab.label = tab.has_separator and (label .. config.separator) or label
    tab.icon, tab.icon_hl = H.get_icon_data(tab.buf_id)
  end
end

-- Decorations (diagnostic and git change counts) -----------------------------
-- Array of `{ text = <string>, hl = <highlight group name> }`
H.make_decorations = function(buf_id, config, diagnostic_signs)
  local res = {}

  if config.show_diagnostics then
    local counts = H.get_diagnostic_counts(buf_id)
    for _, level in ipairs(H.diagnostic_levels) do
      local n = counts[level.severity] or 0
      if n > 0 then table.insert(res, { text = diagnostic_signs[level.severity] .. " " .. n, hl = level.hl }) end
    end
  end

  if config.show_git_changes then
    local add, change, delete = H.get_git_summary(buf_id)
    if (add or 0) > 0 then table.insert(res, { text = '+' .. add, hl = 'MiniTablineGitAdd' }) end
    if (change or 0) > 0 then table.insert(res, { text = '~' .. change, hl = 'MiniTablineGitChange' }) end
    if (delete or 0) > 0 then table.insert(res, { text = '-' .. delete, hl = 'MiniTablineGitDelete' }) end
  end

  return res
end

-- Each decoration is followed by a space, same as labels from `default_format()`
H.concat_decorations = function(decorations, to_string)
  local parts = {}
  for _, deco in ipairs(decorations) do
    table.insert(parts, to_string(deco) .. ' ')
  end
  return table.concat(parts)
end

-- Sign text per severity: from `vim.diagnostic.config().signs.text` (keys can
-- be severity numbers or names), otherwise a letter
H.get_diagnostic_signs = function()
  local signs = vim.diagnostic.config().signs
  local text = type(signs) == 'table' and type(signs.text) == 'table' and signs.text or {}
  local res = {}
  for _, level in ipairs(H.diagnostic_levels) do
    local sign = text[level.severity] or text[level.name]
    sign = type(sign) == 'string' and vim.trim(sign) or ''
    res[level.severity] = sign ~= '' and sign or level.sign
  end
  return res
end

H.get_diagnostic_counts = function(buf_id)
  local counts = H.diagnostic_cache[buf_id]
  if counts == nil then
    counts = vim.diagnostic.count(buf_id)
    H.diagnostic_cache[buf_id] = counts
  end
  return counts
end

-- Added, changed and deleted line counts from 'mini.diff' or 'gitsigns.nvim'
H.get_git_summary = function(buf_id)
  local summary = vim.b[buf_id].minidiff_summary
  if type(summary) == 'table' and summary.add ~= nil then return summary.add, summary.change, summary.delete end
  local status = vim.b[buf_id].gitsigns_status_dict
  if type(status) == 'table' then return status.added, status.changed, status.removed end
end

-- Icon (and its highlight group) as used in `default_format()`, if it can be
-- colored. Uses buffer's full name, same as `default_format()`, so that the
-- icon can later be found inside the formatted label.
H.get_icon_data = function(buf_id)
  if H.get_icon == nil or not H.can_stack_hl then return nil, nil end
  return H.get_icon(vim.api.nvim_buf_get_name(buf_id))
end

H.get_nonunique_buf_ids = function()
  local label_counts = {}
  for _, tab in ipairs(H.tabs) do
    label_counts[tab.label] = (label_counts[tab.label] or 0) + 1
  end

  local res = {}
  for i, tab in ipairs(H.tabs) do
    if label_counts[tab.label] > 1 then table.insert(res, i) end
  end
  return res
end

-- Fit tabline to maximum displayed width -------------------------------------
H.fit_width = function()
  if #H.tabs == 0 then return end

  local cur_buf = vim.api.nvim_get_current_buf()
  if vim.fn.buflisted(cur_buf) == 1 then H.center_buf_id = cur_buf end

  -- Compute label width data
  local center_offset = 1
  local tot_width = 0
  for _, tab in pairs(H.tabs) do
    tab.label_width = H.strwidth(tab.label)
    tab.width_on_left = tot_width

    tot_width = tot_width + tab.label_width

    if tab.buf_id == H.center_buf_id then
      -- Make right end of 'center tab' to be always displayed in center in
      -- case of truncation
      center_offset = tot_width
    end
  end

  local display_interval = H.compute_display_interval(center_offset, tot_width)

  H.truncate_tabs_display(display_interval)
end

H.compute_display_interval = function(center_offset, tabline_width)
  -- left - first character to be displayed (starts with 1)
  -- right - last character to be displayed
  -- Conditions to be satisfied:
  -- 1) right - left + 1 = math.min(tot_width, tabline_width)
  -- 2) 1 <= left <= tabline_width; 1 <= right <= tabline_width

  local tot_width = vim.o.columns - H.strwidth(H.tabpage_section)

  -- Usage of `math.floor` is crucial to avoid non-integer values which might
  -- affect total width of output tabline string.
  -- Using `floor` instead of `ceil` has effect when `tot_width` is odd:
  -- - `floor` makes "true center" to be between second to last and last label
  --   character (usually non-space and space).
  -- - `ceil` - between last character of center label and first character of
  --   next label (both whitespaces).
  local right = math.min(tabline_width, math.floor(center_offset + 0.5 * tot_width))
  local left = math.max(1, right - tot_width + 1)
  right = left + math.min(tot_width, tabline_width) - 1

  return { math.min(left, right), math.max(left, right) }
end

H.truncate_tabs_display = function(display_interval)
  local display_left, display_right = display_interval[1], display_interval[2]

  -- Gather visible tabs
  local tabs, n, first, last = {}, 0, nil, nil
  for i, tab in ipairs(H.tabs) do
    if display_left <= (tab.width_on_left + tab.label_width) and (tab.width_on_left + 1) <= display_right then
      table.insert(tabs, tab)
      n, first, last = n + 1, first or i, i
    end
  end

  -- Remove extra width from first and last tabs if needed
  local extra_on_left = display_left - (tabs[1].width_on_left + 1)
  if extra_on_left > 0 then
    for w = vim.fn.strchars(tabs[1].label) - 1, 1, -1 do
      tabs[1].label = vim.fn.strcharpart(tabs[1].label, 1, w)
      if extra_on_left <= (tabs[1].label_width - H.strwidth(tabs[1].label)) then break end
    end
    -- Compensate for possible overtruncation in case of multicell characters
    display_right = display_right + (tabs[1].label_width - H.strwidth(tabs[1].label) - extra_on_left)
  end

  local extra_on_right = (tabs[n].width_on_left + H.strwidth(tabs[n].label)) - display_right
  if extra_on_right > 0 then
    for w = vim.fn.strchars(tabs[n].label) - 1, 1, -1 do
      tabs[n].label = vim.fn.strcharpart(tabs[n].label, 0, w)
      if extra_on_right <= (tabs[n].label_width - H.strwidth(tabs[n].label)) then break end
    end
  end

  -- Truncate first and/or last tabs if there is anything to the left/right
  H.trunc.needs_left = H.trunc.left ~= '' and (first > 1 or H.strwidth(tabs[1].label) < tabs[1].label_width)
  if H.trunc.needs_left then tabs[1].label = vim.fn.strcharpart(tabs[1].label, 1) end

  H.trunc.needs_right = H.trunc.right ~= '' and (last < #H.tabs or H.strwidth(tabs[n].label) < tabs[n].label_width)
  if H.trunc.needs_right then tabs[n].label = vim.fn.strcharpart(tabs[n].label, 0, H.strwidth(tabs[n].label) - 1) end

  H.tabs = tabs
end

H.cache_trunc_chars = function()
  local trunc_chars = { left = '', right = '' }
  if vim.go.list then
    local listchars = vim.go.listchars
    trunc_chars.left = listchars:match('precedes:(.[^,]*)') or ''
    trunc_chars.right = listchars:match('extends:(.[^,]*)') or ''
  end
  H.trunc = trunc_chars
end

-- Concatenate tabs into single tablien string --------------------------------
H.concat_tabs = function()
  -- NOTE: it is assumed that all padding is incorporated into labels
  local t = {}
  if H.trunc.needs_left then table.insert(t, '%#MiniTablineTrunc#' .. H.trunc.left:gsub('%%', '%%%%')) end
  for _, tab in ipairs(H.tabs) do
    -- Escape '%' in labels
    local label = tab.label:gsub('%%', '%%%%')
    label = H.color_caps(H.color_decorations(H.color_icon(label, tab), tab), tab)
    table.insert(t, tab.hl .. tab.tabfunc .. label)
  end
  if H.trunc.needs_right then table.insert(t, '%#MiniTablineTrunc#' .. H.trunc.right:gsub('%%', '%%%%')) end

  -- Usage of `%X` makes filled space to the right "non-clickable"
  local res = table.concat(t, '') .. '%X%#MiniTablineFill#'

  -- Add tabpage section
  if H.tabpage_section ~= '' then
    local position = H.get_config().tabpage_section
    if position == 'left' then res = '%#MiniTablineTabpagesection#' .. H.tabpage_section .. res end
    if position == 'right' then res = res .. '%=%#MiniTablineTabpagesection#' .. H.tabpage_section end
  end

  return res
end

-- Color first occurrence of tab's icon with icon's highlight group. Done at
-- the very end as labels are treated as plain text while fitting the width.
-- If icon was truncated, it is left as is.
H.color_icon = function(label, tab)
  if tab.icon == nil or tab.icon == '' or tab.icon_hl == nil then return label end
  local from, to = label:find(tab.icon, 1, true)
  if from == nil then return label end
  -- Use `%$` so that icon highlight inherits attributes (like background)
  return label:sub(1, from - 1) .. '%$' .. tab.icon_hl .. '$' .. tab.icon .. tab.hl .. label:sub(to + 1)
end

-- Color tab's decorations with their highlight groups. They are at the end of
-- the label, so the last occurrence of their text is used (the file name can't
-- be matched by mistake). If they were truncated, they are left as is.
H.color_decorations = function(label, tab)
  if not H.can_stack_hl or tab.decorations_text == '' then return label end
  local escape = function(x) return (x:gsub('%%', '%%%%')) end
  local plain = escape(tab.decorations_text)
  local from = H.find_last(label, plain)
  if from == nil then return label end
  local colored = H.concat_decorations(
    tab.decorations,
    function(deco) return '%$' .. deco.hl .. '$' .. escape(deco.text) .. tab.hl end
  )
  return label:sub(1, from - 1) .. colored .. label:sub(from + #plain)
end

-- Color caps of current tab. Left cap starts the label, right cap is the last
-- occurrence of its text (only separator can follow it, which is drawn with
-- `MiniTablineFill` so that it is outside of the tab). If a cap was
-- truncated, it is left as is.
H.color_caps = function(label, tab)
  if tab.caps == nil then return label end
  local escape = function(x) return (x:gsub('%%', '%%%%')) end
  -- `tab.hl` is like '%#MiniTablineCurrent#'
  local cap_hl = '%#' .. tab.hl:sub(3, -2) .. 'Cap#'

  local left = escape(tab.caps.left)
  if left ~= '' and vim.startswith(label, left) then label = cap_hl .. left .. tab.hl .. label:sub(#left + 1) end

  -- Right cap is followed only by separator (if not the last tab), which might
  -- have been truncated away
  local right = escape(tab.caps.right)
  local sep = tab.has_separator and escape(H.get_config().separator) or ''
  for _, from in ipairs({ #label - #sep - #right + 1, #label - #right + 1 }) do
    if right ~= '' and from >= 1 and label:sub(from, from + #right - 1) == right then
      label = label:sub(1, from - 1) .. cap_hl .. right .. '%#MiniTablineFill#' .. label:sub(from + #right)
      break
    end
  end

  return label
end

H.find_last = function(s, pattern)
  local last, init = nil, 1
  while true do
    local from = s:find(pattern, init, true)
    if from == nil then return last end
    last, init = from, from + 1
  end
end

-- Utilities ------------------------------------------------------------------
H.error = function(msg) error('(mini.tabline) ' .. msg, 0) end

H.check_type = function(name, val, ref, allow_nil)
  if type(val) == ref or (ref == 'callable' and vim.is_callable(val)) or (allow_nil and val == nil) then return end
  H.error(string.format('`%s` should be %s, not %s', name, ref, type(val)))
end

H.strwidth = function(x) return vim.api.nvim_strwidth(x) end

H.ensure_get_icon = function(config)
  if not config.show_icons then
    -- Show no icon
    H.get_icon = nil
    return
  elseif H.get_icon ~= nil then
    -- Cache only once
    return
  end

  if _G.MiniIcons ~= nil then
    -- Prefer 'mini.icons'. It caches icons itself (and resets its cache on
    -- its setup), so no extra cache is needed.
    H.get_icon = function(name) return _G.MiniIcons.get('file', name) end
    return
  end

  -- Try falling back to 'nvim-web-devicons'. Remember failure to not search
  -- for it on every redraw (retry only after 'mini.icons' is set up).
  if H.has_devicons == false then return end
  local has_devicons, devicons = pcall(require, 'nvim-web-devicons')
  H.has_devicons = has_devicons
  if not has_devicons then return end

  -- Cache icon and its highlight group per full buffer name, as they are
  -- needed for every tab on every redraw (a renamed buffer gets a new entry).
  -- Use basename because it makes exact file name matching work.
  local cache = {}
  H.get_icon = function(name)
    local res = cache[name]
    if res == nil then
      local icon, hl = devicons.get_icon(vim.fn.fnamemodify(name, ':t'), nil, { default = true })
      res = { icon = icon, hl = hl }
      cache[name] = res
    end
    return res.icon, res.hl
  end
end

return MiniTabline
