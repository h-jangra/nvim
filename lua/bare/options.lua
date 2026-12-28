local M = {}

-- Global options. Window-local values are in editor_win
local options = {
  laststatus = 3,
  mouse = "a",
  number = true,
  wrap = true,
  linebreak = true,
  relativenumber = true,
  scrolloff = 8,
  scrolloffpad = 8,
  showtabline = 0,
  signcolumn = "yes:1",
  termguicolors = true,
  shortmess = "IcFsWu",
  autocomplete = true,
  winborder = "single",
  pumborder = "single",
  foldenable = false,
  foldlevel = 99,
  expandtab = true,
  shiftwidth = 2,
  smartindent = true,
  softtabstop = 2,
  tabstop = 2,
  swapfile = false,
  backupcopy = "yes",
  undofile = true,
  mousescroll = "ver:5,hor:0",
  synmaxcol = 240,
  timeoutlen = 300,
  ttimeoutlen = 10,
  updatetime = 200,
  ignorecase = true,
  smartcase = true
}

function M.apply()
  for name, value in pairs(options) do
    vim.o[name] = value
  end
end

-- Restore the regular editor look in a window that was used as a sidebar.
function M.editor_win(win)
  if not (win and vim.api.nvim_win_is_valid(win)) then
    return
  end
  local wo = vim.wo[win]
  wo.winfixwidth, wo.number, wo.relativenumber, wo.signcolumn = false, true, true, "yes:1"
  wo.statuscolumn, wo.wrap, wo.cursorline = "", true, true
end

M.apply()

return M
