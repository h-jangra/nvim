vim.api.nvim_create_autocmd("TextYankPost", {
  callback = function()
    vim.hl.hl_op({ higroup = "Visual", timeout = 150 })
  end,
})

vim.keymap.set("n", "<leader>cf", function()
  vim.fn.setreg("+", vim.fn.expand("%:p"))
end, { desc = "Copy absolute file path" })

local lsp_format_group = vim.api.nvim_create_augroup("LspFormatOnSave", { clear = true })
vim.api.nvim_create_autocmd("BufWritePre", {
  group = lsp_format_group,
  callback = function(args)
    local buf = args.buf
    local clients = vim.lsp.get_clients({ bufnr = buf })

    -- Organize imports
    for _, client in ipairs(clients) do
      if client:supports_method("textDocument/codeAction") then
        local res = client:request_sync("textDocument/codeAction", {
          textDocument = vim.lsp.util.make_text_document_params(buf),
          context = { only = { "source.organizeImports" } },
        }, 1000, buf)

        for _, action in ipairs(res and res.result or {}) do
          if action.edit then
            vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
          elseif action.command then
            client:exec_cmd(action.command, { bufnr = buf })
          end
        end
        break
      end
    end

    -- Format buffer
    for _, client in ipairs(clients) do
      if client:supports_method("textDocument/formatting") then
        vim.lsp.buf.format({ bufnr = buf, timeout_ms = 1000 })
        break
      end
    end
  end,
})
