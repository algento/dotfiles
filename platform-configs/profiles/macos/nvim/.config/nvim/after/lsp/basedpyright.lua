return {
  settings = {
    basedpyright = {
      disableOrganizeImports = true, -- Ruff handles import sorting
      analysis = {
        typeCheckingMode = "basic",
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        diagnosticMode = "openFilesOnly",
      },
    },
  },
}
