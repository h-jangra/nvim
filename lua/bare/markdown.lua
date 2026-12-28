local M = {}

local icons_mod = require('bare.icons')

local ns = vim.api.nvim_create_namespace('bare.markdown')
local ns_bg = vim.api.nvim_create_namespace('bare.markdown.bg')
local group = vim.api.nvim_create_augroup('BareMarkdown', { clear = true })
local caches = {}

local glyphs = {
  -- h = { '󰲡 ', '󰲣 ', '󰲥 ', '󰲧 ', '󰲩 ', '󰲫 ' },
  h = { '󰉫 ', '󰉬 ', '󰉭 ', '󰉮 ', '󰉯 ', '󰉰 ' },
  bullet = { '●', '○', '◆', '◇' },
  check = { unchecked = '󰄱 ', checked = '󰱒 ', todo = '󰥔 ' },
  dash = '─',
  quote = '▋',
  code_above = '▄',
  code_below = '▀',
  table = { '┌', '┬', '┐', '├', '┼', '┤', '└', '┴', '┘', '│', '─' },
  align = '━',
  link = '󰌹 ',
  web = '󰖟 ',
  email = '󰀓 ',
  image = '󰥶 ',
  footnote = '󰯔 ',
  callouts = {
    note      = { '󰋽 Note', 'BareMarkdownInfo' },
    tip       = { '󰌶 Tip', 'BareMarkdownSuccess' },
    important = { '󰅾 Important', 'BareMarkdownHint' },
    warning   = { '󰀪 Warning', 'BareMarkdownWarn' },
    caution   = { '󰳦 Caution', 'BareMarkdownError' },
    abstract  = { '󰨸 Abstract', 'BareMarkdownInfo' },
    summary   = { '󰨸 Summary', 'BareMarkdownInfo' },
    tldr      = { '󰨸 Tldr', 'BareMarkdownInfo' },
    info      = { '󰋽 Info', 'BareMarkdownInfo' },
    todo      = { '󰗡 Todo', 'BareMarkdownInfo' },
    hint      = { '󰌶 Hint', 'BareMarkdownSuccess' },
    success   = { '󰄬 Success', 'BareMarkdownSuccess' },
    check     = { '󰄬 Check', 'BareMarkdownSuccess' },
    done      = { '󰄬 Done', 'BareMarkdownSuccess' },
    question  = { '󰘥 Question', 'BareMarkdownWarn' },
    help      = { '󰘥 Help', 'BareMarkdownWarn' },
    faq       = { '󰘥 Faq', 'BareMarkdownWarn' },
    attention = { '󰀪 Attention', 'BareMarkdownWarn' },
    failure   = { '󰅖 Failure', 'BareMarkdownError' },
    fail      = { '󰅖 Fail', 'BareMarkdownError' },
    missing   = { '󰅖 Missing', 'BareMarkdownError' },
    danger    = { '󱐌 Danger', 'BareMarkdownError' },
    error     = { '󱐌 Error', 'BareMarkdownError' },
    bug       = { '󰨰 Bug', 'BareMarkdownError' },
    example   = { '󰉹 Example', 'BareMarkdownHint' },
    quote     = { '󱆨 Quote', 'BareMarkdownQuote' },
    cite      = { '󱆨 Cite', 'BareMarkdownQuote' },
  },
}

local hl = {
  h = {
    'BareMarkdownH1', 'BareMarkdownH2', 'BareMarkdownH3',
    'BareMarkdownH4', 'BareMarkdownH5', 'BareMarkdownH6',
  },
  hbg = {
    'BareMarkdownH1Bg', 'BareMarkdownH2Bg', 'BareMarkdownH3Bg',
    'BareMarkdownH4Bg', 'BareMarkdownH5Bg', 'BareMarkdownH6Bg',
  },
  quote = {
    'BareMarkdownQuote1', 'BareMarkdownQuote2', 'BareMarkdownQuote3',
    'BareMarkdownQuote4', 'BareMarkdownQuote5', 'BareMarkdownQuote6',
  },
  code = 'BareMarkdownCode',
  code_info = 'BareMarkdownCodeInfo',
  code_border = 'BareMarkdownCodeBorder',
  inline_code = 'BareMarkdownCodeInline',
  inline_hl = 'BareMarkdownInlineHighlight',
  bullet = 'BareMarkdownBullet',
  dash = 'BareMarkdownDash',
  table_head = 'BareMarkdownTableHead',
  table_row = 'BareMarkdownTableRow',
  link = 'BareMarkdownLink',
  checked = 'BareMarkdownChecked',
  unchecked = 'BareMarkdownUnchecked',
  todo = 'BareMarkdownTodo',
  checked_scope = 'BareMarkdownCheckedScope',
}

local superscripts = {
  ['0'] = '⁰',
  ['1'] = '¹',
  ['2'] = '²',
  ['3'] = '³',
  ['4'] = '⁴',
  ['5'] = '⁵',
  ['6'] = '⁶',
  ['7'] = '⁷',
  ['8'] = '⁸',
  ['9'] = '⁹',
  ['+'] = '⁺',
  ['-'] = '⁻',
  ['='] = '⁼',
  ['('] = '⁽',
  [')'] = '⁾',
  a = 'ᵃ',
  b = 'ᵇ',
  c = 'ᶜ',
  d = 'ᵈ',
  e = 'ᵉ',
  f = 'ᶠ',
  g = 'ᵍ',
  h = 'ʰ',
  i = 'ⁱ',
  j = 'ʲ',
  k = 'ᵏ',
  l = 'ˡ',
  m = 'ᵐ',
  n = 'ⁿ',
  o = 'ᵒ',
  p = 'ᵖ',
  r = 'ʳ',
  s = 'ˢ',
  t = 'ᵗ',
  u = 'ᵘ',
  v = 'ᵛ',
  w = 'ʷ',
  x = 'ˣ',
  y = 'ʸ',
  z = 'ᶻ',
}

-- Cached treesitter queries (parsed once instead of per render).
local queries = {}

local function get_query(lang, src)
  local q = queries[lang]
  if q == nil then
    local ok, parsed = pcall(vim.treesitter.query.parse, lang, src)
    q = ok and parsed or false
    queries[lang] = q
  end
  return q or nil
end

local function to_superscript(s)
  local out = {}
  for i = 1, #s do
    local ch = s:sub(i, i)
    out[i] = superscripts[ch] or superscripts[ch:lower()] or ch
  end
  return table.concat(out)
end

local function blend(fg, bg, alpha)
  local function ch(val, shift)
    return bit.band(bit.rshift(val, shift), 0xff)
  end
  local r = math.floor(ch(fg, 16) * alpha + ch(bg, 16) * (1 - alpha) + 0.5)
  local g = math.floor(ch(fg, 8) * alpha + ch(bg, 8) * (1 - alpha) + 0.5)
  local b = math.floor(ch(fg, 0) * alpha + ch(bg, 0) * (1 - alpha) + 0.5)
  return string.format('#%02x%02x%02x', r, g, b)
end

local function resolved_hl(name)
  return vim.api.nvim_get_hl(0, { name = name, link = false })
end

local function set_hl()
  local links = {
    BareMarkdownH1 = '@markup.heading.1',
    BareMarkdownH2 = '@markup.heading.2',
    BareMarkdownH3 = '@markup.heading.3',
    BareMarkdownH4 = '@markup.heading.4',
    BareMarkdownH5 = 'DiagnosticInfo',
    BareMarkdownH6 = 'DiagnosticHint',
    BareMarkdownCode = 'ColorColumn',
    BareMarkdownCodeInfo = 'Comment',
    BareMarkdownCodeInline = 'BareMarkdownCode',
    BareMarkdownBullet = '@markup.list',
    BareMarkdownDash = 'NonText',
    BareMarkdownQuote = 'Comment',
    BareMarkdownQuote1 = 'DiagnosticInfo',
    BareMarkdownQuote2 = 'DiagnosticHint',
    BareMarkdownQuote3 = 'DiagnosticOk',
    BareMarkdownQuote4 = 'DiagnosticWarn',
    BareMarkdownQuote5 = 'DiagnosticError',
    BareMarkdownQuote6 = 'Comment',
    BareMarkdownTableHead = 'Title',
    BareMarkdownTableRow = 'NonText',
    BareMarkdownLink = '@markup.link',
    BareMarkdownChecked = 'DiagnosticOk',
    BareMarkdownUnchecked = 'DiagnosticWarn',
    BareMarkdownTodo = 'DiagnosticInfo',
    BareMarkdownInfo = 'DiagnosticInfo',
    BareMarkdownSuccess = 'DiagnosticOk',
    BareMarkdownHint = 'DiagnosticHint',
    BareMarkdownWarn = 'DiagnosticWarn',
    BareMarkdownError = 'DiagnosticError',
  }
  for k, v in pairs(links) do
    vim.api.nvim_set_hl(0, k, { link = v, default = true })
  end

  -- Derive subtle tinted backgrounds from the active theme so blur themes still read cleanly.
  local base_bg = resolved_hl('Normal').bg
  for i = 1, 6 do
    local fg = resolved_hl(hl.h[i]).fg
    if fg and base_bg then
      vim.api.nvim_set_hl(0, hl.hbg[i], { bg = blend(fg, base_bg, 0.14), default = true })
    elseif fg then
      vim.api.nvim_set_hl(0, hl.hbg[i], { bg = 'NONE', default = true })
    else
      vim.api.nvim_set_hl(0, hl.hbg[i], { link = 'CursorColumn', default = true })
    end
  end

  local warn_fg = resolved_hl('DiagnosticWarn').fg
  if warn_fg and base_bg then
    vim.api.nvim_set_hl(0, hl.inline_hl, { fg = warn_fg, bg = blend(warn_fg, base_bg, 0.18), default = true })
  elseif warn_fg then
    vim.api.nvim_set_hl(0, hl.inline_hl, { fg = warn_fg, bg = 'NONE', default = true })
  else
    vim.api.nvim_set_hl(0, hl.inline_hl, { link = 'Search', default = true })
  end

  local comment_fg = resolved_hl('Comment').fg
  vim.api.nvim_set_hl(0, hl.checked_scope, { fg = comment_fg, strikethrough = true, default = true })

  local code_bg = resolved_hl(hl.code).bg
  if code_bg then
    vim.api.nvim_set_hl(0, hl.code_border, { fg = code_bg })
  else
    vim.api.nvim_set_hl(0, hl.code_border, { link = hl.dash })
  end
end

local function node_text(node, buf)
  local ok, t = pcall(vim.treesitter.get_node_text, node, buf)
  return ok and t or ''
end

local function child_by_type(node, t)
  for c in node:iter_children() do
    if c:type() == t then return c end
  end
end

local function children_by_type(node, t)
  local out = {}
  for c in node:iter_children() do
    if c:type() == t then out[#out + 1] = c end
  end
  return out
end

local function get_line(buf, row)
  return vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ''
end

local function win_text_width(win)
  local info = vim.fn.getwininfo(win)[1]
  local width = vim.api.nvim_win_get_width(win)
  local textoff = info and info.textoff or 0
  return math.max(width - textoff, 20)
end

local function leading_spaces(s)
  return #(s:match('^ *') or '')
end

local function add_delta(deltas, row, col, delta)
  if not deltas or delta == 0 then return end
  local list = deltas[row]
  if not list then
    list = {}
    deltas[row] = list
  end
  list[#list + 1] = { col = col, delta = delta }
end

local function delta_in(deltas, row, sc, ec)
  local list = deltas[row]
  if not list then return 0 end
  local total = 0
  for _, d in ipairs(list) do
    if d.col >= sc and d.col < ec then total = total + d.delta end
  end
  return total
end

-- Per-render context: bg marks persist across CursorMoved; row marks toggle in O(1).
local function new_ctx(buf, win, cursor, width)
  local row_marks = {}
  return {
    buf = buf,
    win = win,
    cursor = cursor,
    width = width,
    row_marks = row_marks,
    deltas = {},
    seen = {},
    used_blank = {},
    mark = function(self, row, col, opts)
      if opts.end_row and opts.end_row > row then
        pcall(vim.api.nvim_buf_set_extmark, buf, ns_bg, row, col, opts)
        return
      end
      local list = row_marks[row]
      if not list then
        list = {}
        row_marks[row] = list
      end
      list[#list + 1] = { col = col, opts = opts }
      if row ~= self.cursor then
        pcall(vim.api.nvim_buf_set_extmark, buf, ns, row, col, opts)
      end
    end,
    mark_bg = function(_, row, col, opts)
      pcall(vim.api.nvim_buf_set_extmark, buf, ns_bg, row, col, opts)
    end,
    line_bg = function(self, row, col, group_name, priority)
      self:mark_bg(row, col, {
        end_row = row + 1,
        hl_group = group_name,
        hl_eol = true,
        priority = priority or 50,
      })
    end,
    conceal = function(self, row, col, end_col, track_delta)
      if end_col <= col then return end
      local key = row .. ':' .. col .. ':' .. end_col
      if self.seen[key] then return end
      self.seen[key] = true
      self:mark(row, col, { end_col = end_col, conceal = '' })
      if track_delta then
        local w = vim.fn.strdisplaywidth(get_line(buf, row):sub(col + 1, end_col))
        add_delta(self.deltas, row, col, -w)
      end
    end,
    inline_virt = function(self, row, col, text, vhl, track_delta)
      self:mark(row, col, {
        virt_text = { { text, vhl } },
        virt_text_pos = 'inline',
        hl_mode = 'combine',
      })
      if track_delta then
        add_delta(self.deltas, row, col, vim.fn.strdisplaywidth(text))
      end
    end,
  }
end

local function replay_row(buf, row, list)
  if not list then return end
  for _, m in ipairs(list) do
    pcall(vim.api.nvim_buf_set_extmark, buf, ns, row, m.col, m.opts)
  end
end

local function render_heading(ctx, node)
  local buf = ctx.buf
  local sr, sc, er, ec = node:range()
  local last = (ec == 0 and er > sr) and (er - 1) or er

  local lvl = 1
  if node:type() == 'atx_heading' then
    local m = node:child(0)
    if m and m:type():match('^atx_h%d_marker$') then
      lvl = math.min(#(node_text(m, buf):gsub('%s', '')), 6)
      local mr, mc, _, mec = m:range()
      local line = get_line(buf, mr)
      local cover = line:sub(mec + 1, mec + 1) == ' ' and (mec + 1) or mec
      ctx:mark(mr, mc, {
        end_col = cover,
        conceal = '',
        virt_text = { { glyphs.h[lvl], { hl.h[lvl], hl.hbg[lvl] } } },
        virt_text_pos = 'inline',
        hl_mode = 'combine',
      })
    end
  else
    local u = child_by_type(node, 'setext_h2_underline')
    lvl = u and 2 or 1
    ctx:inline_virt(sr, sc, glyphs.h[lvl], { hl.h[lvl], hl.hbg[lvl] })
    local marker = child_by_type(node, u and 'setext_h2_underline' or 'setext_h1_underline')
    if marker then
      local ur, uc, _, uec = marker:range()
      ctx:conceal(ur, uc, uec)
      ctx:mark(ur, uc, { conceal_lines = '' })
    end
  end

  local bg_end = node:type() == 'atx_heading' and last or math.max(sr, last - 1)
  for row = sr, bg_end do
    ctx:line_bg(row, sc, hl.hbg[lvl], 40)
  end
end

local function render_code(ctx, node)
  local buf = ctx.buf
  local sr, sc, er, ec = node:range()
  local last = (ec == 0 and er > sr) and (er - 1) or er
  if last - sr < 2 then return end

  local info = child_by_type(node, 'info_string')
  local lang = ''
  if info then
    local lnode = child_by_type(info, 'language')
    lang = lnode and node_text(lnode, buf) or vim.trim(node_text(info, buf)):gsub('%s.*', '')
  end

  local border_w = math.max(ctx.width - sc, 10)
  for _, delim in ipairs(children_by_type(node, 'fenced_code_block_delimiter')) do
    local dr, dc = delim:range()
    local line = get_line(buf, dr)
    ctx:conceal(dr, dc, #line)
    if dr == sr then
      if lang ~= '' then
        local icon, icon_hl = icons_mod.get(lang)
        ctx:mark(dr, dc, {
          virt_text = {
            { icon .. ' ', { icon_hl, hl.code } },
            { lang,        { hl.code_info, hl.code } },
          },
          virt_text_pos = 'overlay',
          hl_mode = 'combine',
        })
        ctx:line_bg(dr, sc, hl.code, 50)
      else
        ctx:mark(dr, dc, {
          virt_text = { { string.rep(glyphs.code_above, border_w), hl.code_border } },
          virt_text_pos = 'overlay',
        })
      end
    else
      ctx:mark(dr, dc, {
        virt_text = { { string.rep(glyphs.code_below, border_w), hl.code_border } },
        virt_text_pos = 'overlay',
      })
    end
  end

  for row = sr + 1, last - 1 do
    ctx:line_bg(row, sc, hl.code, 50)
  end
end

local function list_level(node)
  local level = 0
  local p = node:parent()
  while p do
    if p:type() == 'list' then level = level + 1 end
    p = p:parent()
  end
  return math.max(level, 1)
end

local function list_index(node)
  local idx = 1
  local prev = node:prev_named_sibling()
  while prev do
    if prev:type() == 'list_item' then idx = idx + 1 end
    prev = prev:prev_named_sibling()
  end
  return idx
end

local function render_checkbox(ctx, marker, cb_node, icon, icon_hl, scope_hl, item_node)
  local buf = ctx.buf
  local mr, mc, _, mec = marker:range()
  local cr, cc, _, cec = cb_node:range()

  -- Hide the list marker before the checkbox so it renders cleanly without a double icon.
  ctx:conceal(mr, mc + leading_spaces(node_text(marker, buf)), mec, true)

  local line = get_line(buf, cr)
  local cover = line:sub(cec + 1, cec + 1) == ' ' and (cec + 1) or cec
  ctx:mark(cr, cc, {
    end_col = cover,
    conceal = '',
    virt_text = { { icon, icon_hl } },
    virt_text_pos = 'inline',
    hl_mode = 'combine',
  })

  if scope_hl then
    local para = child_by_type(item_node, 'paragraph')
    local target = para or item_node
    local _, _, ter, tec = target:range()
    local end_row = (tec == 0 and ter > cr) and (ter - 1) or ter
    local end_col = (tec == 0 and ter > cr) and #get_line(buf, end_row) or tec
    if end_row >= cr and (end_row > cr or end_col > cover) then
      ctx:mark_bg(cr, cover, {
        end_row = end_row,
        end_col = end_col,
        hl_group = scope_hl,
        priority = 60,
      })
    end
  end
end

local function render_list_item(ctx, node)
  local buf = ctx.buf
  local marker = node:child(0)
  if not marker then return end
  local mt = marker:type()

  local cb = child_by_type(node, 'task_list_marker_checked')
  if cb then
    return render_checkbox(ctx, marker, cb, glyphs.check.checked, hl.checked, hl.checked_scope, node)
  end
  cb = child_by_type(node, 'task_list_marker_unchecked')
  if cb then
    return render_checkbox(ctx, marker, cb, glyphs.check.unchecked, hl.unchecked, nil, node)
  end

  local mr, mc, _, mec = marker:range()
  -- Custom [-] todo checkbox inside paragraph -> inline -> shortcut_link.
  local para = child_by_type(node, 'paragraph')
  local inline = para and child_by_type(para, 'inline')
  if inline then
    local txt = node_text(inline, buf)
    if txt:sub(1, 3) == '[-]' then
      local ir, ic = inline:range()
      if ir == mr and ic == mec then
        ctx:conceal(mr, mc + leading_spaces(node_text(marker, buf)), mec, true)
        local line = get_line(buf, ir)
        local cover = line:sub(ic + 4, ic + 4) == ' ' and (ic + 4) or (ic + 3)
        ctx:mark(ir, ic, {
          end_col = cover,
          conceal = '',
          virt_text = { { glyphs.check.todo, hl.todo } },
          virt_text_pos = 'inline',
          hl_mode = 'combine',
        })
        return
      end
    end
  end

  local raw = node_text(marker, buf)
  local pad = string.rep(' ', leading_spaces(raw))

  if mt == 'list_marker_minus' or mt == 'list_marker_plus' or mt == 'list_marker_star' then
    local icon = pad .. glyphs.bullet[((list_level(node) - 1) % #glyphs.bullet) + 1]
    local overflow = vim.fn.strdisplaywidth(icon) > vim.fn.strdisplaywidth(raw)
    ctx:mark(mr, mc, {
      end_col = overflow and mec or nil,
      conceal = overflow and '' or nil,
      virt_text = { { icon, hl.bullet } },
      virt_text_pos = overflow and 'inline' or 'overlay',
    })
  elseif mt == 'list_marker_dot' or mt == 'list_marker_parenthesis' then
    local trimmed = vim.trim(raw)
    local num = tonumber(trimmed:sub(1, #trimmed - 1)) or 0
    local idx = num > 1 and num or list_index(node)
    local label = pad .. string.format('%d.', idx)
    local overflow = vim.fn.strdisplaywidth(label) > vim.fn.strdisplaywidth(raw)
    ctx:mark(mr, mc, {
      end_col = overflow and mec or nil,
      conceal = overflow and '' or nil,
      virt_text = { { label, hl.bullet } },
      virt_text_pos = overflow and 'inline' or 'overlay',
    })
  end
end

local function quote_level(node)
  local level = 0
  local p = node
  while p do
    if p:type() == 'block_quote' then level = level + 1 end
    p = p:parent()
  end
  return math.max(level, 1)
end

local function callout_for(node, buf)
  local para = child_by_type(node, 'paragraph')
  local inline = para and child_by_type(para, 'inline')
  if not inline then return end
  local first_line = node_text(inline, buf):match('^([^\n]*)') or ''
  local kind = first_line:match('^%[!(%w+)%]')
  if not kind then return end
  local def = glyphs.callouts[kind:lower()]
  if not def then return end
  local title = vim.trim(first_line:sub(#kind + 4))
  local icon_only = def[1]:match('^(%S+)') or ''
  local rendered = title ~= '' and (icon_only .. ' ' .. title) or def[1]
  return rendered, def[2], inline, #kind + 3, #first_line
end

local function replace_gt(ctx, node, idx, qhl)
  local sr, sc = node:range()
  local text = node_text(node, ctx.buf)
  local pos, found = 1, 0
  while true do
    local s = text:find('>', pos, true)
    if not s then return end
    found = found + 1
    if found == idx then
      ctx:mark(sr, sc + s - 1, {
        end_col = sc + s,
        virt_text = { { glyphs.quote, qhl } },
        virt_text_pos = 'overlay',
        virt_text_repeat_linebreak = true,
      })
      return
    end
    pos = s + 1
  end
end

local function render_quote(ctx, node)
  local level = quote_level(node)
  local rendered, callout_hl, inline, token_len, line_len = callout_for(node, ctx.buf)
  local qhl = callout_hl or hl.quote[((level - 1) % #hl.quote) + 1]

  if rendered and inline then
    local ir, ic = inline:range()
    local end_col = ic + (line_len > token_len and line_len or token_len)
    ctx:mark(ir, ic, {
      end_col = end_col,
      conceal = '',
      virt_text = { { rendered, callout_hl } },
      virt_text_pos = 'inline',
      hl_mode = 'combine',
    })
  end

  local function walk(n)
    for c in n:iter_children() do
      local t = c:type()
      if t == 'block_quote_marker' then
        if quote_level(c) == level then replace_gt(ctx, c, 1, qhl) end
      elseif t == 'block_continuation' then
        replace_gt(ctx, c, level, qhl)
      end
      if t ~= 'block_quote' then walk(c) end
    end
  end
  walk(node)
end

local function render_dash(ctx, node)
  local sr, sc, _, ec = node:range()
  local w = math.max(ctx.width - sc, 10)
  ctx:mark(sr, sc, {
    end_col = ec,
    virt_text = { { string.rep(glyphs.dash, w), hl.dash } },
    virt_text_pos = 'overlay',
  })
end

local function parse_alignments(delim_node)
  local aligns = {}
  for _, cell in ipairs(children_by_type(delim_node, 'pipe_table_delimiter_cell')) do
    local l = child_by_type(cell, 'pipe_table_align_left') ~= nil
    local r = child_by_type(cell, 'pipe_table_align_right') ~= nil
    if l and r then
      aligns[#aligns + 1] = 'center'
    elseif l then
      aligns[#aligns + 1] = 'left'
    elseif r then
      aligns[#aligns + 1] = 'right'
    else
      aligns[#aligns + 1] = 'default'
    end
  end
  return aligns
end

local function table_border(widths, aligns, pos, is_delim)
  local b = glyphs.table
  local base = b[11]
  local idx = pos == 'above' and 1 or (pos == 'body' and 4 or 7)
  local parts = {}
  for i, w in ipairs(widths) do
    local a = is_delim and aligns[i] or 'default'
    if is_delim and w >= 3 and a == 'left' then
      parts[i] = glyphs.align .. string.rep(base, w - 1)
    elseif is_delim and w >= 3 and a == 'right' then
      parts[i] = string.rep(base, w - 1) .. glyphs.align
    elseif is_delim and w >= 3 and a == 'center' then
      parts[i] = glyphs.align .. string.rep(base, w - 2) .. glyphs.align
    else
      parts[i] = string.rep(base, w)
    end
  end
  return b[idx] .. table.concat(parts, b[idx + 1]) .. b[idx + 2]
end

local function adjust_ws(ctx, row, col, cur, want, right_side)
  if want > cur then
    ctx:mark(row, col, {
      virt_text = { { string.rep(' ', want - cur), 'Normal' } },
      virt_text_pos = 'inline',
      priority = 10,
    })
  elseif want < cur then
    local trim = cur - want
    local s = right_side and (col - trim) or col
    ctx:mark(row, s, { end_col = s + trim, conceal = '', priority = 10 })
  end
end

-- Place table top/bottom border on an adjacent empty line to avoid virt_lines scroll jitter.
local function place_table_border(ctx, anchor_row, above, text, bhl)
  local target_row = above and (anchor_row - 1) or (anchor_row + 1)
  local line_count = vim.api.nvim_buf_line_count(ctx.buf)
  if target_row >= 0 and target_row < line_count and not ctx.used_blank[target_row] then
    local target = get_line(ctx.buf, target_row)
    if target:match('^%s*$') then
      ctx.used_blank[target_row] = true
      ctx:mark_bg(target_row, 0, {
        virt_text = { { text, bhl } },
        virt_text_pos = 'overlay',
      })
      return
    end
  end
  ctx:mark_bg(anchor_row, 0, {
    virt_lines = { { { text, bhl } } },
    virt_lines_above = above,
  })
end

local function fit_widths(widths, avail)
  local cols = #widths
  local budget = avail - (cols + 1)
  if budget <= cols * 3 then
    local out = {}
    for i = 1, cols do out[i] = 3 end
    return out
  end
  local out = vim.list_extend({}, widths)
  local sum = 0
  for _, w in ipairs(out) do sum = sum + w end
  while sum > budget do
    local max_i, max_w = 1, out[1]
    for i = 2, cols do
      if out[i] > max_w then max_i, max_w = i, out[i] end
    end
    if max_w <= 3 then break end
    out[max_i] = max_w - 1
    sum = sum - 1
  end
  return out
end

-- Build display units from a table cell, applying already-recorded inline conceals/icons/hls.
local function cell_units(ctx, row, c_start, c_end, base_hl)
  local marks = ctx.row_marks[row] or {}
  local hides, inserts, hls = {}, {}, {}
  for _, m in ipairs(marks) do
    local o = m.opts
    if o.conceal == '' and o.end_col and m.col < c_end and o.end_col > c_start then
      hides[#hides + 1] = { m.col, o.end_col }
    end
    if o.virt_text_pos == 'inline' and o.virt_text and m.col >= c_start and m.col < c_end then
      inserts[#inserts + 1] = { col = m.col, vt = o.virt_text }
    end
    if o.hl_group and o.end_col and m.col < c_end and o.end_col > c_start then
      hls[#hls + 1] = { m.col, o.end_col, o.hl_group, o.priority or 0 }
    end
  end
  table.sort(inserts, function(a, b) return a.col < b.col end)

  local function is_hidden(col)
    for _, h in ipairs(hides) do
      if col >= h[1] and col < h[2] then return true end
    end
    return false
  end

  local function hl_at(col)
    local best, best_p = base_hl, -1
    for _, h in ipairs(hls) do
      if col >= h[1] and col < h[2] and h[4] > best_p then
        best, best_p = h[3], h[4]
      end
    end
    return best
  end

  local line = get_line(ctx.buf, row)
  local units = {}
  local ins_i = 1
  local col = c_start
  while col < c_end do
    while ins_i <= #inserts and inserts[ins_i].col <= col do
      for _, chunk in ipairs(inserts[ins_i].vt) do
        local text, ch_hl = chunk[1], type(chunk[2]) == 'string' and chunk[2] or base_hl
        local n = vim.fn.strchars(text)
        for i = 0, n - 1 do
          local ch = vim.fn.strcharpart(text, i, 1)
          units[#units + 1] = { ch = ch, w = vim.fn.strdisplaywidth(ch), hl = ch_hl }
        end
      end
      ins_i = ins_i + 1
    end
    local ch = vim.fn.strcharpart(line:sub(col + 1), 0, 1)
    if ch == '' then break end
    if not is_hidden(col) then
      units[#units + 1] = { ch = ch, w = vim.fn.strdisplaywidth(ch), hl = hl_at(col) }
    end
    col = col + #ch
  end
  return units
end

local function coalesce_units(units, first, last)
  local chunks = {}
  for i = first, last do
    local u = units[i]
    local prev = chunks[#chunks]
    if prev and prev[2] == u.hl then
      prev[1] = prev[1] .. u.ch
    else
      chunks[#chunks + 1] = { u.ch, u.hl }
    end
  end
  return chunks
end

local function wrap_units(units, max_w)
  max_w = math.max(max_w, 1)
  if #units == 0 then return { {} } end
  local lines = {}
  local start = 1
  while start <= #units do
    while start <= #units and units[start].ch == ' ' do start = start + 1 end
    if start > #units then break end
    local w, last_space, i = 0, nil, start
    while i <= #units do
      local uw = units[i].w
      if w + uw > max_w and i > start then break end
      w = w + uw
      if units[i].ch == ' ' then last_space = i end
      i = i + 1
    end
    local stop = i - 1
    local next_start = i
    if i <= #units and last_space and last_space >= start then
      stop = last_space - 1
      next_start = last_space + 1
    end
    while stop >= start and units[stop].ch == ' ' do stop = stop - 1 end
    lines[#lines + 1] = coalesce_units(units, start, stop)
    start = next_start
  end
  return #lines > 0 and lines or { {} }
end

local function pad_chunks(chunks, target_w, align, base_hl)
  local cw = 0
  for _, c in ipairs(chunks) do cw = cw + vim.fn.strdisplaywidth(c[1]) end
  local extra = math.max(target_w - cw, 0)
  local pad_l, pad_r
  if align == 'right' then
    pad_r = extra > 0 and 1 or 0
    pad_l = extra - pad_r
  elseif align == 'center' then
    pad_l = math.floor(extra / 2)
    pad_r = extra - pad_l
  else
    pad_l = extra > 0 and 1 or 0
    pad_r = extra - pad_l
  end
  local out = {}
  if pad_l > 0 then out[#out + 1] = { string.rep(' ', pad_l), base_hl } end
  for _, c in ipairs(chunks) do out[#out + 1] = c end
  if pad_r > 0 then out[#out + 1] = { string.rep(' ', pad_r), base_hl } end
  return out
end

local function render_table(ctx, node)
  local buf = ctx.buf
  local header = child_by_type(node, 'pipe_table_header')
  local delim = child_by_type(node, 'pipe_table_delimiter_row')
  if not header or not delim then return end

  local rows = { header }
  for _, r in ipairs(children_by_type(node, 'pipe_table_row')) do
    rows[#rows + 1] = r
  end

  local aligns = parse_alignments(delim)
  local cols = #aligns
  if cols == 0 then return end

  local widths = {}
  for i = 1, cols do widths[i] = 3 end

  local parsed = {}
  for _, r in ipairs(rows) do
    local rr = r:range()
    local line = get_line(buf, rr)
    local pipes = children_by_type(r, '|')
    if #pipes ~= cols + 1 then
      local thl = r == header and hl.table_head or hl.table_row
      for _, p in ipairs(pipes) do
        local pr, pc, _, pec = p:range()
        ctx:mark(pr, pc, { end_col = pec, virt_text = { { glyphs.table[10], thl } }, virt_text_pos = 'overlay' })
      end
      return
    end

    local cells = {}
    for i = 1, cols do
      local _, _, _, psc = pipes[i]:range()
      local _, pec = pipes[i + 1]:range()
      local raw = line:sub(psc + 1, pec)
      local ls, content, rs = raw:match('^(%s*)(.-)(%s*)$')
      if content == '' then
        cells[i] = { psc = psc, pec = pec, empty = true, content_w = 0 }
      else
        local c_start = psc + #ls
        local c_end = pec - #rs
        local d = delta_in(ctx.deltas, rr, c_start, c_end)
        local cw = math.max(vim.fn.strdisplaywidth(content) + d, 0)
        cells[i] = {
          psc = psc,
          pec = pec,
          c_start = c_start,
          c_end = c_end,
          cur_l = #ls,
          cur_r = #rs,
          content_w = cw,
        }
        widths[i] = math.max(widths[i], cw + 2)
      end
    end
    parsed[#parsed + 1] = { row = rr, pipes = pipes, cells = cells, is_head = r == header }
  end

  local _, indent_col = header:range()
  local indent = string.rep(' ', indent_col)

  local total_w = indent_col + cols + 1
  for _, w in ipairs(widths) do total_w = total_w + w end
  local wrap = vim.wo[ctx.win].wrap and total_w > ctx.width

  local wrapped_rows
  if wrap then
    widths = fit_widths(widths, ctx.width - indent_col)
    wrapped_rows = {}
    for ri, r in ipairs(parsed) do
      local base_hl = r.is_head and hl.table_head or 'Normal'
      local thl = r.is_head and hl.table_head or hl.table_row
      local cell_frags = {}
      local height = 1
      for i, c in ipairs(r.cells) do
        local frags = c.empty and { {} } or
        wrap_units(cell_units(ctx, r.row, c.c_start, c.c_end, base_hl), widths[i] - 2)
        cell_frags[i] = frags
        if #frags > height then height = #frags end
      end
      local lines = {}
      for f = 1, height do
        local vt = {}
        if indent_col > 0 then vt[#vt + 1] = { indent, 'Normal' } end
        vt[#vt + 1] = { glyphs.table[10], thl }
        for i = 1, cols do
          for _, chunk in ipairs(pad_chunks(cell_frags[i][f] or {}, widths[i], aligns[i], base_hl)) do
            vt[#vt + 1] = chunk
          end
          vt[#vt + 1] = { glyphs.table[10], thl }
        end
        lines[f] = vt
      end
      wrapped_rows[ri] = lines
    end
  end

  local top_text = indent .. table_border(widths, aligns, 'above', false)
  local dr, dc, _, dec = delim:range()
  local delim_text = table_border(widths, aligns, 'body', true)
  local bot_text = indent .. table_border(widths, aligns, 'below', false)

  local first_row = parsed[1].row
  local last_row = parsed[#parsed].row

  place_table_border(ctx, first_row, true, top_text, hl.table_head)

  local dline = get_line(buf, dr)
  ctx:mark(dr, dc, {
    end_col = math.max(dec, #dline),
    conceal = '',
    virt_text = { { delim_text, hl.table_head } },
    virt_text_pos = 'inline',
    hl_mode = 'combine',
  })

  if wrap then
    for ri, r in ipairs(parsed) do
      -- Replace raw inline marks on this row with the wrapped fragment lines.
      ctx.row_marks[r.row] = nil
      vim.api.nvim_buf_clear_namespace(buf, ns, r.row, r.row + 1)
      local line = get_line(buf, r.row)
      local frags = wrapped_rows[ri]
      ctx:mark(r.row, 0, {
        end_col = #line,
        conceal = '',
        virt_text = frags[1],
        virt_text_pos = 'inline',
        hl_mode = 'combine',
      })
      if #frags > 1 then
        local extra = {}
        for f = 2, #frags do extra[#extra + 1] = frags[f] end
        ctx:mark(r.row, 0, { virt_lines = extra })
      end
    end
  else
    for _, r in ipairs(parsed) do
      local thl = r.is_head and hl.table_head or hl.table_row
      for _, p in ipairs(r.pipes) do
        local pr, pc, _, pec = p:range()
        ctx:mark(pr, pc, { end_col = pec, virt_text = { { glyphs.table[10], thl } }, virt_text_pos = 'overlay' })
      end
      for i, c in ipairs(r.cells) do
        local target = widths[i]
        if c.empty then
          adjust_ws(ctx, r.row, c.psc, c.pec - c.psc, target, false)
        else
          local extra = target - c.content_w
          local a = aligns[i]
          local want_l, want_r
          if a == 'right' then
            want_r = 1
            want_l = extra - 1
          elseif a == 'center' then
            want_l = math.floor(extra / 2)
            want_r = extra - want_l
          else
            want_l = 1
            want_r = extra - 1
          end
          adjust_ws(ctx, r.row, c.c_start, c.cur_l, want_l, false)
          adjust_ws(ctx, r.row, c.c_end, c.cur_r, want_r, true)
        end
      end
    end
  end

  place_table_border(ctx, last_row, false, bot_text, hl.table_row)
end

local function in_ranges(ranges, col, end_col)
  if not ranges then return false end
  for _, r in ipairs(ranges) do
    if col < r[2] and end_col > r[1] then return true end
  end
  return false
end

local function render_inline(ctx, parser)
  local inline_parser = parser:children()['markdown_inline']
  if not inline_parser then return end

  local q = get_query('markdown_inline', [[
    (code_span) @code
    (emphasis_delimiter) @delim
    (inline_link) @link
    (image) @image
    (uri_autolink) @uri
    (email_autolink) @email
    (shortcut_link) @shortcut
    (inline) @inline
  ]])
  if not q then return end

  local buf = ctx.buf
  local code_ranges = {}
  local inlines = {}

  for _, tree in ipairs(inline_parser:trees()) do
    for id, node in q:iter_captures(tree:root(), buf, 0, -1) do
      local name = q.captures[id]
      local sr, sc, er, ec = node:range()

      if name == 'code' then
        if sr == er then
          local list = code_ranges[sr] or {}
          list[#list + 1] = { sc, ec }
          code_ranges[sr] = list
        end
        ctx:mark(sr, sc, { end_row = er, end_col = ec, hl_group = hl.inline_code, priority = 50 })
        for _, d in ipairs(children_by_type(node, 'code_span_delimiter')) do
          local dr, dc, der, dec = d:range()
          if dr == der then ctx:conceal(dr, dc, dec, true) end
        end
      elseif name == 'delim' then
        if sr == er then ctx:conceal(sr, sc, ec, true) end
      elseif name == 'link' or name == 'image' then
        if sr == er then
          local is_img = name == 'image'
          local text = child_by_type(node, is_img and 'image_description' or 'link_text')
          local dest = child_by_type(node, 'link_destination')
          if text then
            local _, tsc, _, tec = text:range()
            local icon = glyphs.link
            if is_img then
              icon = glyphs.image
            elseif dest and node_text(dest, buf):match('^https?://') then
              icon = glyphs.web
            end
            ctx:conceal(sr, sc, tsc, true)
            ctx:conceal(sr, tec, ec, true)
            ctx:inline_virt(sr, sc, icon, hl.link, true)
            ctx:mark(sr, tsc, { end_col = tec, hl_group = hl.link, priority = 80 })
          end
        end
      elseif name == 'uri' or name == 'email' then
        if sr == er then
          local icon = name == 'email' and glyphs.email or glyphs.web
          ctx:conceal(sr, sc, sc + 1, true)
          ctx:conceal(sr, ec - 1, ec, true)
          ctx:inline_virt(sr, sc, icon, hl.link, true)
          ctx:mark(sr, sc, { end_col = ec, hl_group = hl.link, priority = 80 })
        end
      elseif name == 'shortcut' then
        if sr == er then
          local ref = node_text(node, buf):match('^%[%^(.+)%]$')
          if ref then
            local rendered = glyphs.footnote .. to_superscript(ref)
            local raw_w = vim.fn.strdisplaywidth(node_text(node, buf))
            ctx:mark(sr, sc, {
              end_col = ec,
              conceal = '',
              virt_text = { { rendered, hl.link } },
              virt_text_pos = 'inline',
              hl_mode = 'combine',
            })
            add_delta(ctx.deltas, sr, sc, vim.fn.strdisplaywidth(rendered) - raw_w)
          end
        end
      elseif name == 'inline' then
        inlines[#inlines + 1] = node
      end
    end
  end

  -- Obsidian / GFM-style ==highlight== spans inside inline nodes (skipping code spans).
  for _, node in ipairs(inlines) do
    local sr, sc, er, ec = node:range()
    local last = (ec == 0 and er > sr) and (er - 1) or er
    for row = sr, last do
      local line = get_line(buf, row)
      local rsc = row == sr and sc or 0
      local rec = row == er and ec or #line
      local text = line:sub(rsc + 1, rec)
      local pos = 1
      while true do
        local s, e = text:find('==[^=]+==', pos)
        if not s then break end
        local hs, he = rsc + s - 1, rsc + e
        if not in_ranges(code_ranges[row], hs, he) then
          ctx:conceal(row, hs, hs + 2, true)
          ctx:conceal(row, he - 2, he, true)
          ctx:mark(row, hs + 2, { end_col = he - 2, hl_group = hl.inline_hl, priority = 70 })
        end
        pos = e + 1
      end
    end
  end
end

local function apply_win_opts(win)
  if not (win and vim.api.nvim_win_is_valid(win)) then return end
  if vim.w[win].bare_md_saved then return end
  vim.w[win].bare_md_saved = {
    conceallevel = vim.wo[win].conceallevel,
    concealcursor = vim.wo[win].concealcursor,
  }
  vim.wo[win].conceallevel = 3
  vim.wo[win].concealcursor = ''
end

local function restore_win_opts(win)
  if not (win and vim.api.nvim_win_is_valid(win)) then return end
  local saved = vim.w[win].bare_md_saved
  if not saved then return end
  vim.wo[win].conceallevel = saved.conceallevel
  vim.wo[win].concealcursor = saved.concealcursor
  vim.w[win].bare_md_saved = nil
end

local function render(buf, force)
  if not vim.api.nvim_buf_is_valid(buf) then return end
  if vim.bo[buf].filetype ~= 'markdown' then return end

  -- shortcut: uses the buffer's first visible window; upgrade to per-win state if rendering split views independently.
  local win = vim.fn.bufwinid(buf)
  if win == -1 or not vim.api.nvim_win_is_valid(win) then return end

  apply_win_opts(win)

  local cursor = vim.api.nvim_win_get_cursor(win)[1] - 1
  local tick = vim.api.nvim_buf_get_changedtick(buf)
  local width = win_text_width(win)
  local wrap = vim.wo[win].wrap
  local cache = caches[buf]

  -- Fast path: only cursor moved — toggle the old and new rows without re-parsing or touching ns_bg.
  if not force and cache and cache.tick == tick and cache.width == width and cache.wrap == wrap then
    local old = cache.cursor
    if old == cursor then return end
    local count = vim.api.nvim_buf_line_count(buf)
    if old and old < count then
      vim.api.nvim_buf_clear_namespace(buf, ns, old, old + 1)
      replay_row(buf, old, cache.row_marks[old])
    end
    vim.api.nvim_buf_clear_namespace(buf, ns, cursor, cursor + 1)
    cache.cursor = cursor
    return
  end

  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  vim.api.nvim_buf_clear_namespace(buf, ns_bg, 0, -1)

  local ok_parser, parser = pcall(vim.treesitter.get_parser, buf, 'markdown')
  if not ok_parser or not parser then return end
  local trees = parser:parse(true)
  if not trees or not trees[1] then return end

  local ctx = new_ctx(buf, win, cursor, width)
  -- Inline pass first so table column widths reflect concealed syntax accurately.
  render_inline(ctx, parser)

  local q = get_query('markdown', [[
    (atx_heading) @h
    (setext_heading) @h
    (fenced_code_block) @code
    (thematic_break) @dash
    (list_item) @item
    (block_quote) @quote
    (pipe_table) @table
  ]])
  if not q then return end

  for id, node in q:iter_captures(trees[1]:root(), buf, 0, -1) do
    local name = q.captures[id]
    if name == 'h' then
      render_heading(ctx, node)
    elseif name == 'code' then
      render_code(ctx, node)
    elseif name == 'dash' then
      render_dash(ctx, node)
    elseif name == 'item' then
      render_list_item(ctx, node)
    elseif name == 'quote' then
      render_quote(ctx, node)
    elseif name == 'table' then
      render_table(ctx, node)
    end
  end

  caches[buf] = {
    cursor = cursor,
    tick = tick,
    width = width,
    wrap = wrap,
    row_marks = ctx.row_marks,
  }
end

local function attach(buf)
  if vim.b[buf].bare_md_attached or vim.bo[buf].filetype ~= 'markdown' then return end
  vim.b[buf].bare_md_attached = true

  local timer = vim.uv.new_timer()
  local function schedule()
    if not timer or timer:is_closing() then return end
    timer:stop()
    timer:start(50, 0, vim.schedule_wrap(function()
      render(buf)
    end))
  end

  -- Cursor movement uses the O(1) row-toggle fast path so scrolling stays instant.
  vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
    group = group,
    buffer = buf,
    callback = function() render(buf) end,
  })
  vim.api.nvim_create_autocmd({ 'TextChanged', 'TextChangedI', 'WinResized' }, {
    group = group,
    buffer = buf,
    callback = schedule,
  })
  vim.api.nvim_create_autocmd('BufWinEnter', {
    group = group,
    buffer = buf,
    callback = function() render(buf) end,
  })
  vim.api.nvim_create_autocmd('BufWinLeave', {
    group = group,
    buffer = buf,
    callback = function() restore_win_opts(vim.fn.bufwinid(buf)) end,
  })
  vim.api.nvim_create_autocmd('BufWipeout', {
    group = group,
    buffer = buf,
    callback = function()
      caches[buf] = nil
      if timer and not timer:is_closing() then
        timer:stop()
        timer:close()
      end
    end,
  })

  render(buf, true)
end

function M.setup()
  set_hl()
  vim.api.nvim_create_autocmd('ColorScheme', {
    group = group,
    callback = function()
      set_hl()
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == 'markdown' then
          render(buf, true)
        end
      end
    end,
  })
  vim.api.nvim_create_autocmd('OptionSet', {
    group = group,
    pattern = 'wrap',
    callback = function()
      local buf = vim.api.nvim_get_current_buf()
      vim.schedule(function() render(buf) end)
    end,
  })
  vim.api.nvim_create_autocmd('FileType', {
    group = group,
    pattern = 'markdown',
    callback = function(args) attach(args.buf) end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == 'markdown' then
      attach(buf)
    end
  end
end

return M
