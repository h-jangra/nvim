local M = { history = {} }
local ui = require("bare.ui")
local ns = vim.api.nvim_create_namespace("bare_notify")

local active, MAX_HISTORY = {}, 100
local active_win, active_buf, hist_win
local dismiss = {} -- notif -> vim.async task, so M.clear() can cancel pending timeouts

local levels = {
  [vim.log.levels.ERROR] = { "󰅚 ", "DiagnosticError" },
  [vim.log.levels.WARN] = { "󰀦 ", "DiagnosticWarn" },
  [vim.log.levels.INFO] = { "󰋼 ", "DiagnosticInfo" },
  [vim.log.levels.DEBUG] = { "󰌵 ", "DiagnosticHint" },
  [vim.log.levels.TRACE] = { "󰌵 ", "DiagnosticHint" },
}

local function get_level(lvl)
  lvl = type(lvl) == "string" and vim.log.levels[lvl:upper()] or lvl
  return levels[lvl] or levels[vim.log.levels.INFO]
end

local function build_lines(notifs, is_hist)
  if is_hist and #notifs == 0 then
    return { " No notification history " }, { { 0, "Comment", 0, -1 } }, 25
  end
  local lines, hls, max_w = {}, {}, 0
  for _, n in ipairs(notifs) do
    local time = is_hist and ("[" .. n.time .. "] ") or ""
    local pfx = time .. n.icon .. (n.title and ("[" .. n.title .. "] ") or "")
    local pad = string.rep(" ", #pfx)
    for i, line in ipairs(n.lines) do
      local s = " " .. (i == 1 and pfx or pad) .. line .. " "
      lines[#lines + 1] = s
      max_w = math.max(max_w, vim.fn.strdisplaywidth(s))
      local lnum = #lines - 1
      if is_hist then
        if i == 1 then
          hls[#hls + 1] = { lnum, "Comment", 1, 1 + #time }
          hls[#hls + 1] = { lnum, n.hl, 1 + #time, 1 + #pfx }
        end
      else
        hls[#hls + 1] = { lnum, n.hl, 0, -1 }
      end
    end
  end
  return lines, hls, max_w
end

local function set_content(buf, lines, hls)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, h in ipairs(hls) do
    local row, group, start_col, end_col = h[1], h[2], math.max(h[3], 0), h[4]
    local opts = { hl_group = group }
    if end_col < 0 then
      opts.end_row, opts.end_col = row + 1, 0
    else
      opts.end_col = end_col
    end
    vim.api.nvim_buf_set_extmark(buf, ns, row, start_col, opts)
  end

  vim.bo[buf].modifiable = false
end

local function update_active()
  if #active == 0 then
    if active_win and vim.api.nvim_win_is_valid(active_win) then
      vim.api.nvim_win_close(active_win, true)
      active_win = nil
    end
    return
  end

  local lines, hls, w = build_lines(active, false)
  w = math.max(1, math.min(w, math.floor(vim.o.columns * 0.6)))
  local h = #lines
  active_buf, active_win = ui.float({
    buf = active_buf,
    win = active_win,
    width = w,
    height = h,
    row = math.max(0, vim.o.lines - h - vim.o.cmdheight - 1),
    col = math.max(0, vim.o.columns - w - 1),
    border = "none",
    enter = false,
    focusable = false,
    zindex = 250,
  })
  vim.bo[active_buf].bufhidden = "wipe"
  set_content(active_buf, lines, hls)
end

function M.notify(msg, level, opts)
  opts = opts or {}
  local info = get_level(level)
  local notif = {
    time = os.date("%H:%M:%S"),
    title = opts.title,
    lines = vim.split(type(msg) == "string" and msg or vim.inspect(msg), "\n", { plain = true }),
    icon = info[1],
    hl = info[2],
  }

  table.insert(active, notif)
  table.insert(M.history, notif)
  if #M.history > MAX_HISTORY then
    table.remove(M.history, 1)
  end

  dismiss[notif] = vim.async.run(function()
    vim.async.sleep(opts.timeout or 3000)
    dismiss[notif] = nil
    for i, n in ipairs(active) do
      if n == notif then
        table.remove(active, i)
        break
      end
    end
    update_active()
  end)

  vim.schedule(update_active)
end

function M.clear()
  for _, task in pairs(dismiss) do
    task:close()
  end
  dismiss = {}
  active = {}
  update_active()
end

function M.clear_history()
  M.history = {}
  if hist_win and vim.api.nvim_win_is_valid(hist_win) then
    vim.api.nvim_win_close(hist_win, true)
    hist_win = nil
  end
end

function M.show_history()
  if hist_win and vim.api.nvim_win_is_valid(hist_win) then
    vim.api.nvim_win_close(hist_win, true)
    hist_win = nil
    return
  end

  local lines, hls = build_lines(M.history, true)
  local buf, win = ui.float({
    lines = lines,
    height = math.min(#lines, math.floor(vim.o.lines * 0.6)),
    title = string.format(" Notifications (%d) ", #M.history),
  })
  hist_win = win

  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "bare_notify_history"
  set_content(buf, lines, hls)

  for _, k in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", k, function()
      if hist_win and vim.api.nvim_win_is_valid(hist_win) then
        vim.api.nvim_win_close(hist_win, true)
        hist_win = nil
      end
    end, { buf = buf, silent = true, nowait = true })
  end
  for _, k in ipairs({ "c", "C" }) do
    vim.keymap.set("n", k, M.clear_history, { buf = buf, silent = true, nowait = true })
  end

  if #lines > 0 then
    vim.api.nvim_win_set_cursor(win, { #lines, 0 })
  end
end

local diag_sig = {}

local function notify_diagnostics(buf)
  if not vim.api.nvim_buf_is_valid(buf) or buf ~= vim.api.nvim_get_current_buf() then return end
  local diags = vim.diagnostic.get(buf)
  local sig = table.concat(vim.tbl_map(function(d)
    return string.format("%s:%s:%s", d.lnum, d.severity or 0, d.message)
  end, diags), "\n")
  if diag_sig[buf] == sig then return end
  diag_sig[buf] = sig
  if #diags == 0 then return end

  local sev = vim.diagnostic.severity.HINT
  for _, d in ipairs(diags) do
    sev = math.min(sev, d.severity or sev)
  end
  local lines = {}
  for i, d in ipairs(diags) do
    if i > 5 then
      lines[#lines + 1] = string.format("… +%d more", #diags - 5)
      break
    end
    local lnum = (d.lnum or 0) + 1
    local src = d.source and (d.source .. ": ") or ""
    lines[#lines + 1] = string.format("L%d: %s%s", lnum, src, vim.trim(d.message:gsub("\n", " ")))
  end
  vim.notify(table.concat(lines, "\n"), sev, { title = "Diagnostics (" .. #diags .. ")", timeout = 5000 })
end

function M.setup()
  vim.notify = M.notify

  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("BareNotifySave", { clear = true }),
    callback = function(args)
      local name = vim.api.nvim_buf_get_name(args.buf)
      if vim.bo[args.buf].buftype == "" and name ~= "" then
        vim.notify("Saved " .. vim.fn.fnamemodify(name, ":~:."), vim.log.levels.INFO)
      end
    end,
  })

  vim.api.nvim_create_autocmd("DiagnosticChanged", {
    group = vim.api.nvim_create_augroup("BareNotifyDiagnostics", { clear = true }),
    callback = function(args)
      vim.schedule(function() notify_diagnostics(args.buf) end)
    end,
  })

  vim.api.nvim_create_autocmd("BufDelete", {
    group = vim.api.nvim_create_augroup("BareNotifyDiagCleanup", { clear = true }),
    callback = function(args) diag_sig[args.buf] = nil end,
  })

  for _, cmd in ipairs({ "w", "write", "update", "wa", "wall" }) do
    vim.cmd(string.format(
      "cnoreabbrev <expr> %s (getcmdtype() ==# ':' && getcmdline() ==# '%s') ? 'silent %s' : '%s'",
      cmd, cmd, cmd, cmd
    ))
  end

  vim.api.nvim_create_user_command("NotifyHistory", M.show_history, {
    desc = "Show notification history floating window",
  })
end

return M
