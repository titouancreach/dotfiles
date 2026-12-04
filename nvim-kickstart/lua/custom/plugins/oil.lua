-- Edit the filesystem like a buffer (icons come from mini.icons, set up in init.lua)
vim.pack.add { 'https://github.com/stevearc/oil.nvim' }

local oil = require 'oil'

-- yazi-style sorting: `,` then a key. Lowercase is the useful order, uppercase reverses it.
local sorts = {
  n = { desc = 'name A→Z', sort = { { 'type', 'asc' }, { 'name', 'asc' } } },
  N = { desc = 'name Z→A', sort = { { 'type', 'asc' }, { 'name', 'desc' } } },
  m = { desc = 'newest first', sort = { { 'mtime', 'desc' }, { 'name', 'asc' } } },
  M = { desc = 'oldest first', sort = { { 'mtime', 'asc' }, { 'name', 'asc' } } },
  s = { desc = 'biggest first', sort = { { 'size', 'desc' }, { 'name', 'asc' } } },
  S = { desc = 'smallest first', sort = { { 'size', 'asc' }, { 'name', 'asc' } } },
}

-- Directories that open newest-first instead of alphabetically
local dir_defaults = {
  [vim.fs.normalize '~/Downloads'] = sorts.m.sort,
}

-- Sorts picked with `,` + key, remembered per directory for the session
local picked = {}

-- Show the column being sorted on, so the order makes sense at a glance
local function columns_for(sort)
  local key = sort[1][1]
  if key == 'mtime' or key == 'size' then
    return { 'icon', key }
  end
  return { 'icon' }
end

-- Oil's sort and columns are global, so re-apply them for whichever directory is shown
local function apply(dir)
  dir = vim.fs.normalize(dir)
  local sort = picked[dir] or dir_defaults[dir] or sorts.n.sort
  local config = require 'oil.config'
  if not vim.deep_equal(config.view_options.sort, sort) then
    oil.set_sort(sort)
  end
  local columns = columns_for(sort)
  if not vim.deep_equal(config.columns, columns) then
    oil.set_columns(columns)
  end
end

-- `,` waits for the next key with no timeout, so a slow `,` + key never
-- falls through to flash's `,` (repeat f/t)
local function pick_sort()
  vim.api.nvim_echo({ { 'Sort: n/N name  m/M date  s/S size', 'Comment' } }, false, {})
  local ok, key = pcall(vim.fn.getcharstr)
  vim.api.nvim_echo({ { '' } }, false, {})
  local s = ok and sorts[key]
  local dir = oil.get_current_dir()
  if s and dir then
    picked[vim.fs.normalize(dir)] = s.sort
    apply(dir)
  end
end

-- Same picker as neo-tree's `Y`: choose which form of the path goes to the clipboard
local function copy_path()
  local entry = oil.get_cursor_entry()
  local dir = oil.get_current_dir()
  if not entry or not dir then
    return
  end
  local path = dir .. entry.name
  local modify = vim.fn.fnamemodify
  local choices = {
    { label = 'Absolute path', value = path },
    { label = 'Path relative to CWD', value = modify(path, ':.') },
    { label = 'Path relative to HOME', value = modify(path, ':~') },
    { label = 'Filename', value = entry.name },
  }
  vim.ui.select(choices, {
    prompt = 'Copy to clipboard:',
    format_item = function(item)
      return string.format('%-25s %s', item.label, item.value)
    end,
  }, function(choice)
    if choice then
      vim.fn.setreg('+', choice.value)
      vim.notify('Copied: ' .. choice.value)
    end
  end)
end

oil.setup {
  columns = columns_for(sorts.n.sort),
  view_options = { sort = sorts.n.sort },
  keymaps = {
    [','] = { callback = pick_sort, desc = 'Sort (yazi-style)', mode = 'n' },
    ['Y'] = { callback = copy_path, desc = 'Copy path', mode = 'n' },
  },
}
vim.keymap.set('n', '-', '<CMD>Oil<CR>', { desc = 'Open parent directory' })

vim.api.nvim_create_autocmd('BufEnter', {
  pattern = 'oil://*',
  callback = function()
    local dir = oil.get_current_dir()
    if dir then
      apply(dir)
    end
  end,
})
