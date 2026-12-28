-- Install https://github.com/jfernandez/mdserve/releases/tag/v1.1.0
require("bare.preview").setup(function()
  local file = vim.api.nvim_buf_get_name(0)
  return vim.system({ "mdserve", file, "--open" })
end)
