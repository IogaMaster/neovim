vim.keymap.set('n', 'n', 'nzzzv')
vim.keymap.set('n', 'N', 'Nzzzv')

vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })
vim.keymap.set('v', 'J', ":m '>+1<CR>gv=gv")
vim.keymap.set('v', 'K', ":m '<-2<CR>gv=gv")
vim.keymap.set('x', '<leader>p', [["_dP]]) -- paste WON'T copy
vim.keymap.set('n', 'Q', '<nop>')
vim.keymap.set('n', '<leader>w', '<C-w>')
vim.keymap.set('n', '<leader><Tab>', '<cmd>bnext<cr>')

vim.keymap.set('n', '<leader>rp', ':%s/\\<<C-r><C-w>\\>/<C-r><C-w>/gI<Left><Left><Left>') -- Replace all instance of current word in file
vim.keymap.set('v', '<leader>rp', ':s/\\<<C-r><C-w>\\>/<C-r><C-w>/gI<Left><Left><Left>') -- Replace all instance of current word in file

vim.keymap.set('v', '<Tab>', '>gv', { remap = false, desc = 'Indent right' })
vim.keymap.set('v', '<S-Tab>', '<gv', { remap = false, desc = 'Indent left' })

local function get_closer(chars)
  local openers = { ['('] = ')', ['['] = ']', ['{'] = '}', ['<'] = '>' }
  if #chars == 1 and openers[chars] then
    return openers[chars]
  end
  local reversed = chars:reverse()
  return reversed
    :gsub('[%(%[%{<]', function(m)
      return openers[m] or m
    end)
    :gsub('[%]%}%)>]', function(m)
      for k, v in pairs(openers) do
        if v == m then
          return k
        end
      end
      return m
    end)
end

vim.keymap.set('v', '<leader>ss', function()
  -- Prompt for the surround string (immediately handles any length)
  vim.ui.input({ prompt = 'Surround with: ' }, function(raw)
    if not raw or raw == '' then
      return
    end

    local left = vim.fn.escape(raw, [[/\]])
    local right = vim.fn.escape(get_closer(raw), [[/\]])

    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'nx', false)

    vim.schedule(function()
      local cmd = string.format([['<,'>s/\%%V\s*\zs\(\S.*\S\|\S\)\ze\s*\%%V/%s&%s/g]], left, right)
      pcall(vim.cmd, cmd)
    end)
  end)
end)

vim.keymap.set('v', '<leader>sS', function()
  vim.ui.input({ prompt = 'Surround with: ' }, function(raw)
    if not raw or raw == '' then
      return
    end

    local left = vim.fn.escape(raw, [[/\]])
    local right = vim.fn.escape(get_closer(raw), [[/\]])

    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'nx', false)

    vim.schedule(function()
      local cmd = string.format([['<,'>s/\%%V.*\%%V/%s&%s/]], left, right)
      pcall(vim.cmd, cmd)
    end)
  end)
end)
-- Unset arrow keys
vim.cmd [[
    noremap <Left> <Nop>
    noremap <Right> <Nop>
    noremap <Up> <Nop>
    noremap <Down> <Nop>
    inoremap <Left> <Nop>
    inoremap <Right> <Nop>
    inoremap <Up> <Nop>
    inoremap <Down> <Nop>
]]

-- Disable Mouse
vim.cmd [[
    set mouse=
]]

-- Fix nvim 0.12 double input
vim.api.nvim_create_autocmd('VimEnter', {
  callback = function()
    io.stdout:write '\027[>1u'
  end,
})

vim.api.nvim_create_autocmd('VimLeavePre', {
  callback = function()
    io.stdout:write '\027[<1u'
  end,
})

-- Close buffers
vim.keymap.set('n', '<leader>bc', ':bd | bd #<cr>')

--- MC
local mc_ns = vim.api.nvim_create_namespace 'nvim.multicursor'
local vis_ns = vim.api.nvim_create_namespace 'nvim.multicursor.visuals'

local function has_cursors(buf)
  return #vim.api.nvim_buf_get_extmarks(buf or 0, mc_ns, 0, -1, {}) > 0
end

local function render(buf)
  vim.api.nvim_buf_clear_namespace(buf, vis_ns, 0, -1)
  local marks = vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, {})
  if #marks == 0 then
    return
  end

  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  vim.api.nvim_buf_set_extmark(buf, vis_ns, row, 0, {
    virt_text = { { string.format('  %d cursors', #marks + 1), 'Comment' } },
    virt_text_pos = 'eol',
  })
end

local group = vim.api.nvim_create_augroup('MultiCursor', { clear = true })

vim.api.nvim_create_autocmd('BufEnter', {
  group = group,
  callback = function(ev)
    vim.keymap.set({ 'n', 'x' }, ';', function()
      local first = vim.fn.mode() == 'n' and not has_cursors(ev.buf)
      return first and 'Qq=' or 'Q'
    end, { buffer = ev.buf, expr = true })
  end,
})

vim.keymap.set({ 'n', 'x' }, 'g;', function()
  local text
  if vim.fn.mode():find '[vV\22]' then
    local saved = vim.fn.getreg '"'
    local saved_type = vim.fn.getregtype '"'
    vim.cmd 'normal! y'
    text = vim.fn.getreg '"'
    vim.fn.setreg('"', saved, saved_type)
    -- Place cursor at the start of the visual selection before jumping
    vim.cmd 'normal! `['
  else
    text = vim.fn.expand '<cword>'
  end

  if not text or text == '' or text:find '\n' then
    return
  end

  local was_active = has_cursors()
  if was_active then
    vim.cmd 'normal! q='
  end
  vim.cmd 'normal! Q'
  vim.fn.search('\\c' .. vim.fn.escape(text, '\\/.*$^~[]'), 'W')
  vim.cmd 'normal! q='
end, { silent = true })

for _, dir in ipairs { 'h', 'j', 'k', 'l' } do
  vim.keymap.set('n', '<C-' .. dir .. '>', function()
    return has_cursors() and ('q=' .. dir .. 'q=') or ('<C-w>' .. dir)
  end, { expr = true })
end

vim.keymap.set('n', '<CR>', function()
  return has_cursors() and 'q=' or '<CR>'
end, { expr = true })

vim.keymap.set('n', '<Esc>', function()
  if has_cursors() then
    vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
    vim.api.nvim_buf_clear_namespace(0, vis_ns, 0, -1)
  end
  vim.cmd 'nohlsearch'
end, { silent = true })

vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI', 'ModeChanged', 'TextChanged', 'TextChangedI' }, {
  group = group,
  callback = function(ev)
    render(ev.buf)
  end,
})
