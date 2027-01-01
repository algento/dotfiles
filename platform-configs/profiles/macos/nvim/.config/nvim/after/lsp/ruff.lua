return {
  on_attach = function(client, _)
    -- Disable hover/signature help in favor of basedpyright
    client.server_capabilities.signatureHelpProvider = false
    client.server_capabilities.hoverProvider = false
  end,
}
