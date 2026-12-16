-- Most basic config
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.opt.laststatus = 3
vim.cmd [[
    let g:loaded_netrw       = 1
    let g:loaded_netrwPlugin = 1
]]

-- Disable Mouse
vim.cmd [[
    set mouse=
]]

vim.cmd [[set undodir=~/.cache/vim/undodir]]

-- Settings
vim.opt.nu = true
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.wrap = false
vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undodir = os.getenv 'HOME' .. '/.vim/undodir'
vim.opt.undofile = true
vim.opt.hlsearch = false
vim.opt.incsearch = true
vim.opt.termguicolors = true
vim.opt.scrolloff = 8
vim.opt.signcolumn = 'yes'
vim.opt.isfname:append '@-@'
vim.opt.updatetime = 50
vim.opt.spelllang = 'en_us'
vim.opt.spell = true
vim.o.winborder = 'rounded'

require('vim._core.ui2').enable { enable = true }

-- Neovide
if vim.g.neovide then
  vim.o.guifont = 'JetBrains Mono Nerd Font:h14'
  vim.g.neovide_cursor_vfx_mode = 'railgun'
end

-- Clipboard
-- Make it work on wsl
vim.opt.clipboard = 'unnamedplus'
if vim.fn.has 'wsl' == 1 then
  vim.g.clipboard = {
    name = 'WslClipboard',
    copy = {
      ['+'] = 'clip.exe',
      ['*'] = 'clip.exe',
    },
    paste = {
      ['+'] = 'powershell.exe -c [Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace("`r", ""))',
      ['*'] = 'powershell.exe -c [Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace("`r", ""))',
    },
    cache_enabled = 0,
  }
end

-- Make no name uneditable
vim.api.nvim_create_autocmd('BufEnter', {
  callback = function()
    if vim.fn.bufname() == '' and vim.bo.buftype == '' then
      vim.bo.buftype = 'nofile'
      vim.bo.bufhidden = 'wipe'
      vim.bo.modifiable = false
    end
  end,
})

vim.keymap.set('n', '<leader>sw', function()
  vim.opt.list = not vim.opt.list:get()
end, { desc = 'Toggle whitespace visibility' })
vim.opt.listchars = {
  lead = '•',
  trail = '•',
  tab = '→ ', -- Shows leading (and other) tabs
}
