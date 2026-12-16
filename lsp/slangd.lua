return {
  cmd = { 'slangd' },
  filetypes = { 'hlsl', 'shaderslang' },
  settings = {
    slang = {
      inlayHints = {
        deducedTypes = true,
        parameterNames = true,
      },
    },
  },
}
