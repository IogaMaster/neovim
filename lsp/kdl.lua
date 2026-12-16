-- ~/.config/nvim/lsp/kdl_ls.lua
return {
  cmd = { 'kdl-lsp' },
  filetypes = { 'kdl' },
  root_markers = { 'schema.kdl', 'ols.json', '.git' },
  settings = {
    kdl = {
      schema = 'schema.kdl',
    },
  },
}
