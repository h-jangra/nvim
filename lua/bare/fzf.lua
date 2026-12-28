local M = {}
local ui = require("bare.ui")

local function run(command, on_select)
  if vim.fn.executable("fzf") == 0 then
    return
  end

  local outfile = vim.fn.tempname()
  local bufnr, winid = ui.float()

  vim.bo[bufnr].bufhidden = "wipe"

  vim.api.nvim_create_autocmd("TermClose", {
    buffer = bufnr,
    once = true,
    callback = function()
      vim.schedule(function()
        pcall(vim.api.nvim_win_close, winid, true)
        local ok, lines = pcall(vim.fn.readfile, outfile)
        vim.fn.delete(outfile)

        if ok and #lines > 0 then
          for i, l in ipairs(lines) do lines[i] = l:gsub("[\r\n]+$", "") end
          local first = lines[1] or ""
          local second = lines[2]
          if first ~= "" or (second and second ~= "") then
            on_select(first, lines)
          end
        end
      end)
    end,
  })

  vim.fn.jobstart({ "sh", "-c", command .. " > " .. outfile }, { term = true })
  vim.cmd.startinsert()
end

function M.files()
  run("fzf --prompt='Files> '", function(file)
    if file == "" then return end
    vim.cmd("edit " .. vim.fn.fnameescape(file))
    require("bare.options").apply()
    vim.cmd("FileTreeClose")
  end)
end

function M.grep()
  if vim.fn.executable("rg") == 0 then
    return
  end

  local preview = vim.fn.executable("bat") == 1 and "bat --style=numbers --color=always --highlight-line {2} {1}"
      or "cat {1}"

  local rg = "rg --column --line-number --no-heading --color=always --smart-case {q} || true"
  local query = vim.fn.getreg("/")
  local word = query:match("^\\V\\<(.*)\\>$") or query:match("^\\v\\<(.*)\\>$")
  query = word or query:gsub("^\\[vVmM]", ""):gsub("^\\<", ""):gsub("\\>$", "")
  local query_arg = query ~= "" and (" --query=" .. vim.fn.shellescape(query)) or ""
  local start = query ~= "" and (" --bind " .. vim.fn.shellescape("start:reload:" .. rg)) or ""

  local command = string.format(
    'fzf --ansi --disabled --print-query --prompt="Grep> " --delimiter=: '
    .. '--preview="%s" --preview-window="right:60%%:wrap:+{2}-/2" '
    .. "--bind %s%s%s",
    preview,
    vim.fn.shellescape("change:reload:sleep 0.1; " .. rg),
    start,
    query_arg
  )

  run(command, function(_, lines)
    local q = lines[1] or ""
    local line = lines[2]
    if q ~= "" then
      vim.fn.setreg("/", q)
      vim.fn.histadd("/", q)
    end
    if not line or line == "" then return end
    local file, lnum, col = line:match("([^:]+):(%d+):(%d+)")
    if file and lnum and col then
      vim.cmd("edit " .. vim.fn.fnameescape(file))
      vim.api.nvim_win_set_cursor(0, { tonumber(lnum), tonumber(col) - 1 })
      vim.cmd("normal! zz")
      require("bare.options").apply()
    end
  end)
end

function M.setup()
  vim.keymap.set("n", "<leader><leader>", M.files, { desc = "Open FZF" })
  vim.keymap.set("n", "<leader>fg", M.grep, { desc = "Open Grep" })
end

return M
