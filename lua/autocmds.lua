-- Odin package header
vim.api.nvim_create_autocmd({ 'BufNewFile', 'BufReadPost' }, {
  group = vim.api.nvim_create_augroup('odin_package_header', { clear = true }),
  pattern = '*.odin',
  callback = function(args)
    if vim.api.nvim_buf_line_count(args.buf) > 1 or vim.api.nvim_buf_get_lines(args.buf, 0, 1, false)[1] ~= '' then
      return
    end

    local filepath = vim.api.nvim_buf_get_name(args.buf)
    local dir = vim.fn.fnamemodify(filepath, ':h')

    local root = vim.fs.root(dir, { 'ols.json', 'tyr.lock', '.git' })
    local pkg_name = 'main'

    if root and dir ~= root then
      local rel_path = dir:sub(#root + 2)
      rel_path = rel_path:gsub('[/\\]src$', ''):gsub('[/\\]src[/\\]', '_'):gsub('^src[/\\]', '')
      if rel_path == '' or rel_path == 'src' then
        pkg_name = 'main'
      else
        pkg_name = rel_path:gsub('[/\\]', '_')
      end
    end

    pkg_name = pkg_name:gsub('[^%w_]', '_')

    vim.api.nvim_buf_set_lines(args.buf, 0, -1, false, {
      'package ' .. pkg_name,
      '',
      '',
    })

    local win = vim.fn.bufwinid(args.buf)
    if win ~= -1 then
      vim.api.nvim_win_set_cursor(win, { 3, 0 })
    end
  end,
})
