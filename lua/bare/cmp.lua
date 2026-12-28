-- Native LSP completion
vim.opt.pumheight = 10
vim.opt.completeopt = { "menu", "menuone", "noselect", "popup", "nosort" }
vim.opt.complete = "o,.,w,b"

local icons = {
  Text = "󰉿",
  Method = "󰆧",
  Function = "󰊕",
  Constructor = "",
  Field = "󰜢",
  Variable = "󰀫",
  Class = "󰠱",
  Interface = "",
  Module = "󰕳",
  Property = "󰜢",
  Unit = "󰑭",
  Value = "󰎠",
  Enum = "",
  Keyword = "󰌋",
  Snippet = "",
  Color = "󰏘",
  File = "󰈙",
  Reference = "󰈇",
  Folder = "󰉋",
  EnumMember = "󰒻",
  Constant = "󰏿",
  Struct = "󰙅",
  Event = "",
  Operator = "󰆕",
  TypeParameter = "󰊄",
}

local function format(item)
  local kinds = vim.lsp.protocol.CompletionItemKind
  return {
    abbr = (icons[kinds[item.kind]] or "") .. " " .. item.label,
    kind = kinds[item.kind],
    sortText = "0" .. (item.sortText or item.label),
  }
end

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or not client:supports_method("textDocument/completion") then return end

    local provider = client.server_capabilities.completionProvider or {}
    local chars = provider.triggerCharacters or {}
    for c in ("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$@"):gmatch(".") do
      if not vim.tbl_contains(chars, c) then table.insert(chars, c) end
    end
    provider.triggerCharacters = chars
    client.server_capabilities.completionProvider = provider

    vim.lsp.completion.enable(true, client.id, args.buf, {
      autotrigger = true,
      convert = format,
    })
  end,
})

vim.keymap.set("i", "<C-Space>", function()
  return "<C-n>"
end, { expr = true })

vim.keymap.set("i", "<C-f>", "<C-x><C-f>")

vim.keymap.set("i", "<Tab>", function()
  if vim.snippet.active({ direction = 1 }) then
    vim.snippet.jump(1)
  elseif vim.fn.pumvisible() == 1 then
    return "<C-n>"
  else
    return "<Tab>"
  end
end, { expr = true })

vim.keymap.set("i", "<S-Tab>", function()
  if vim.snippet.active({ direction = -1 }) then
    vim.snippet.jump(-1)
  elseif vim.fn.pumvisible() == 1 then
    return "<C-p>"
  else
    return "<S-Tab>"
  end
end, { expr = true })

vim.keymap.set("i", "<CR>", function()
  return vim.fn.pumvisible() == 1 and "<C-y>" or "<CR>"
end, { expr = true })
