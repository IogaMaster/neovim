return {
  cmd = { 'slangd' },
  filetypes = { 'hlsl', 'shaderslang' },
  root_markers = { '.git' },
  settings = {
    slang = {
      predefinedMacros = {},
      inlayHints = {
        deducedTypes = true,
        parameterNames = true,
      },
    },
  },
}
