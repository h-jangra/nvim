local M = {}
local a, f = vim.api, vim.fn

local modes = {
  n = "N",
  i = "I",
  v = "V",
  V = "V-L",
  ["\22"] = "V-B",
  R = "R",
  s = "S",
  c = "C",
  r = "R",
  t = "T"
}

local function git()
  local file = f.expand("%:p")
  local dir = file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd()
  local root = vim.fs.root(dir, ".git")
  if not root then return "" end

  local gitdir = vim.fs.joinpath(root, ".git")
  local x = io.open(gitdir)
  if x then
    local line = x:read("*l")
    x:close()
    local path = line and line:match("^gitdir:%s*(.+)")
    if path then
      gitdir = vim.fs.isabs(path) and path or vim.fs.normalize(vim.fs.joinpath(root, path))
    end
  end

  x = io.open(vim.fs.joinpath(gitdir, "HEAD"))
  if not x then return "" end
  local line = x:read("*l")
  x:close()

  local branch = line and (line:match("ref: refs/heads/(.+)") or line:sub(1, 7))
  return branch and " " .. branch or ""
end

local function lsp()
  local names = vim.tbl_map(function(c) return c.name end, vim.lsp.get_clients({ bufnr = 0 }))
  return table.concat(names, ", ")
end

local diag_highlights = {
  [vim.diagnostic.severity.ERROR] = "%#StlDiagErr#󰅚 ",
  [vim.diagnostic.severity.WARN] = "%#StlDiagWarn#󰀦 ",
  [vim.diagnostic.severity.INFO] = "%#StlDiagInfo#󰋼 ",
  [vim.diagnostic.severity.HINT] = "%#StlDiagHint#󰌵 ",
}

vim.diagnostic.config({
  status = {
    format = function(counts)
      local out = {}
      for _, sev in ipairs({
        vim.diagnostic.severity.ERROR,
        vim.diagnostic.severity.WARN,
        vim.diagnostic.severity.INFO,
        vim.diagnostic.severity.HINT,
      }) do
        if (counts[sev] or 0) > 0 then
          out[#out + 1] = diag_highlights[sev] .. counts[sev]
        end
      end
      return table.concat(out, " ")
    end,
  },
})

function M.statusline()
  local raw = a.nvim_get_mode().mode
  local mode = modes[raw] or "N"
  local mh = "%#StlMode" .. (mode:match("^[NVIRCT]") or "N") .. "#"

  local file = f.expand("%:~:.")
  file = file == "" and "Untitled" or vim.bo.buftype == "terminal" and "Terminal" or file

  local left = {
    mh .. " " .. mode .. " %#StlBase#", (vim.bo.modified and "%#StlModified#" or "%#StlBase#") .. file
  }

  local g = git()
  if g ~= "" then left[#left + 1] = "%#StlGitBranch#" .. g end

  local d = vim.diagnostic.status(0)
  if d ~= "" then left[#left + 1] = d end

  local right = {}
  local l = lsp()
  if l ~= "" then right[#right + 1] = "%#StlLsp# " .. l end

  local r = table.concat(right, " ")
  return table.concat(left, " ") .. " %#StatusLine# %= " .. (r ~= "" and r .. " %#StlBase#" or "") .. mh .. " %L "
end

local g = a.nvim_create_augroup("StlEvents", { clear = true })

a.nvim_create_autocmd(
  { "DiagnosticChanged", "LspAttach", "LspDetach", "RecordingEnter", "RecordingLeave", "ColorScheme" },
  { group = g, callback = function() vim.cmd.redrawstatus() end }
)

vim.o.statusline = "%!v:lua.require('bare.status').statusline()"

return M
