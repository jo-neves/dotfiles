function OnLspAttach(client, bufnr)
  -- format on save (one augroup per buffer so attaching a client to one
  -- buffer never clears the format autocmd of another)
  if client.server_capabilities.documentFormattingProvider then
    local group = vim.api.nvim_create_augroup("Format" .. bufnr, { clear = true })

    vim.api.nvim_create_autocmd("BufWritePre", {
      group = group,
      buffer = bufnr,
      callback = function() vim.lsp.buf.format({ bufnr = bufnr, async = false }) end
    })
  end

  -- Enable completion triggered by <c-x><c-o>
  vim.bo[bufnr].omnifunc = 'v:lua.vim.lsp.omnifunc'

  if client.server_capabilities.documentSymbolProvider then
    require("nvim-navic").attach(client, bufnr)
  end
end
