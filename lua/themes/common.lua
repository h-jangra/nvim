local M = {}

local function blend(a, b, alpha)
  local out = "#"
  for i = 2, 6, 2 do
    local x = tonumber(a:sub(i, i + 1), 16)
    local y = tonumber(b:sub(i, i + 1), 16)
    out = out .. string.format("%02x", math.floor(x * alpha + y * (1 - alpha) + 0.5))
  end
  return out
end

function M.create(name, colors)
  local c = colors
  local theme = {
    name = name,
    colors = colors,
    config = { blur = true },
  }

  function theme.setup(opts)
    if opts then
      theme.config = vim.tbl_deep_extend("force", theme.config, opts)
    end

    vim.cmd("hi clear")
    if vim.fn.exists("syntax_on") == 1 then
      vim.cmd("syntax reset")
    end

    vim.g.colors_name = name

    local blur = theme.config.blur
    local bg = blur and c.none or c.bg
    local bg_alt = blur and c.none or c.bg_alt
    local bg_dark = blur and c.none or c.bg_dark
    local bg_status = blur and c.none or c.border_muted

    local function tint(color)
      if blur then return "NONE" end
      return blend(color, c.bg, 0.18)
    end

    local highlights = {
      -- Basic UI
      Normal = { fg = c.fg, bg = blur and "NONE" or c.bg },
      NormalFloat = { fg = c.fg, bg = blur and "NONE" or c.bg_alt },
      SignColumn = { bg = blur and "NONE" or c.bg },
      NormalNC = { link = "Normal" },
      Comment = { fg = c.fg_subtle, italic = true },

      -- Syntax
      Constant = { fg = c.orange },
      String = { fg = c.green },
      Character = { link = "String" },
      Identifier = { fg = c.accent_alt },
      Function = { fg = c.blue },
      Statement = { fg = c.purple },
      Operator = { fg = c.cyan },
      Keyword = { fg = c.purple, italic = true },
      Exception = { fg = c.red },
      PreProc = { fg = c.yellow },
      Include = { fg = c.purple },
      Define = { link = "Include" },
      Macro = { link = "Include" },
      Type = { fg = c.yellow },
      StorageClass = { fg = c.purple },
      Structure = { link = "StorageClass" },
      Typedef = { link = "StorageClass" },
      Special = { fg = c.blue },
      SpecialChar = { fg = c.pink },
      Tag = { fg = c.orange },
      Delimiter = { fg = c.fg_muted },
      SpecialComment = { fg = c.fg_muted },
      Debug = { fg = c.red },
      Title = { fg = c.blue, bold = true },

      -- Treesitter
      ["@variable"] = { fg = c.fg },
      ["@variable.builtin"] = { fg = c.red },
      ["@variable.parameter"] = { fg = c.red, italic = true },
      ["@variable.member"] = { fg = c.accent_alt },
      ["@property"] = { fg = c.accent_alt },
      ["@module"] = { fg = c.accent_alt, italic = true },
      ["@constructor"] = { fg = c.yellow },
      ["@constant.builtin"] = { fg = c.orange, italic = true },
      ["@function.builtin"] = { fg = c.cyan },
      ["@type.builtin"] = { fg = c.yellow, italic = true },
      ["@string.escape"] = { fg = c.pink },
      ["@string.regexp"] = { fg = c.pink },
      ["@tag"] = { fg = c.blue },
      ["@tag.attribute"] = { fg = c.yellow, italic = true },
      ["@tag.delimiter"] = { fg = c.fg_subtle },
      ["@lsp.type.variable"] = {},

      -- Markdown
      ["@markup.heading.1"] = { fg = c.red, bold = true },
      ["@markup.heading.2"] = { fg = c.orange, bold = true },
      ["@markup.heading.3"] = { fg = c.yellow, bold = true },
      ["@markup.heading.4"] = { fg = c.green, bold = true },
      ["@markup.link"] = { fg = c.blue },
      ["@markup.link.url"] = { fg = c.cyan, underline = true },
      ["@markup.raw"] = { fg = c.green },
      ["@markup.list"] = { fg = c.cyan },

      -- UI elements
      LineNr = { fg = c.fg_subtle },
      CursorLineNr = { fg = c.orange, bold = true },
      CursorLine = { bg = c.bg_alt },
      CursorColumn = { bg = c.bg_alt },
      ColorColumn = { bg = c.bg_dark },
      Conceal = { fg = c.border },
      Cursor = { fg = c.bg, bg = c.fg },
      Directory = { fg = c.blue },
      EndOfBuffer = { fg = c.bg },
      ErrorMsg = { fg = c.red },
      WarningMsg = { fg = c.yellow },
      Folded = { fg = c.blue, bg = c.bg_alt },
      FoldColumn = { fg = c.highlight, bg = bg },
      MatchParen = { fg = c.orange, bg = c.border_muted, bold = true },
      NonText = { fg = c.border },
      FloatBorder = { fg = c.accent, bg = bg },
      FloatTitle = { fg = c.accent, bold = true },
      FloatFooter = { fg = c.fg_subtle, italic = true },
      NotifyFloat = { fg = c.fg, bg = bg_alt },
      NotifyFloatBorder = { fg = c.accent, bg = bg_alt },
      WinSeparator = { fg = c.border },

      -- Dimmed & multiple cursors
      Dimmed = { fg = c.highlight },
      MultiCursor = { fg = c.bg, bg = c.orange },
      MultiCursorMain = { fg = c.bg, bg = c.cyan, bold = true },

      -- Status line and tabs
      StatusLine = { fg = c.fg, bg = bg_alt },
      StatusLineNC = { fg = c.fg_subtle, bg = bg_alt },
      TabLine = { fg = c.fg_subtle, bg = bg_alt },
      TabLineFill = { bg = bg_dark },
      TabLineSel = { fg = c.bg_dark, bg = c.accent },

      -- Winbar / bufferline
      WinBar = {},
      WinBarNC = {},
      WinBarActive = { fg = c.bg, bg = c.accent, bold = true },
      WinBarInactive = { fg = c.fg_muted, bg = c.bg_alt },

      -- Statusline segments
      StlBase = { fg = c.fg_muted, bg = bg_status },
      StlModified = { fg = c.green, bg = bg_status },
      StlGitBranch = { fg = c.cyan, bg = bg_status },
      StlLsp = { fg = c.cyan, bg = bg_status },
      StlDiagErr = { fg = c.red, bg = bg_status },
      StlDiagWarn = { fg = c.yellow, bg = bg_status },
      StlDiagInfo = { fg = c.cyan, bg = bg_status },
      StlDiagHint = { fg = c.fg_subtle, bg = bg_status },
      StlModeN = { fg = c.bg, bg = c.accent, bold = true },
      StlModeI = { fg = c.bg, bg = c.fg, bold = true },
      StlModeV = { fg = c.bg, bg = c.cyan, bold = true },
      StlModeR = { fg = c.bg, bg = c.green, bold = true },
      StlModeC = { fg = c.bg, bg = c.purple, bold = true },
      StlModeT = { fg = c.bg, bg = c.cyan, bold = true },

      -- Visual mode & search
      Visual = { bg = c.selection },
      Search = { fg = c.fg, bg = c.highlight },
      IncSearch = { fg = c.bg_dark, bg = c.orange },
      CurSearch = { link = "IncSearch" },

      -- Completion menu
      Pmenu = { fg = c.fg, bg = bg },
      PmenuSel = { fg = c.accent, bg = c.border_muted, bold = true },
      PmenuSbar = { bg = bg },
      PmenuThumb = { bg = c.accent },
      PmenuMatch = { fg = c.orange, bold = true },
      PmenuMatchSel = { link = "PmenuMatch" },
      PmenuBorder = { fg = c.cyan, bg = bg },
      PmenuShadow = { fg = c.cyan, bg = bg },

      -- Diagnostics
      DiagnosticError = { fg = c.red },
      DiagnosticWarn = { fg = c.yellow },
      DiagnosticInfo = { fg = c.blue },
      DiagnosticHint = { fg = c.cyan },
      DiagnosticUnderlineError = { undercurl = true, sp = c.red },
      DiagnosticUnderlineWarn = { undercurl = true, sp = c.yellow },
      DiagnosticUnderlineInfo = { undercurl = true, sp = c.blue },
      DiagnosticUnderlineHint = { undercurl = true, sp = c.cyan },
      DiagnosticVirtualTextError = { fg = c.red, bg = tint(c.red) },
      DiagnosticVirtualTextWarn = { fg = c.yellow, bg = tint(c.yellow) },
      DiagnosticVirtualTextInfo = { fg = c.blue, bg = tint(c.blue) },
      DiagnosticVirtualTextHint = { fg = c.cyan, bg = tint(c.cyan) },
      DiagnosticUnnecessary = { fg = c.fg_subtle },

      -- LSP
      LspReferenceText = { bg = c.border_muted },
      LspReferenceRead = { link = "LspReferenceText" },
      LspReferenceWrite = { link = "LspReferenceText" },
      LspInlayHint = { fg = c.fg_subtle, bg = bg_dark, italic = true },
      LspSignatureActiveParameter = { fg = c.orange, bold = true },
      LspGhostText = { fg = c.highlight, italic = true },

      -- Special
      Todo = { fg = c.bg, bg = c.yellow },
      Underlined = { underline = true },
      Bold = { fg = c.fg, bold = true },
      Italic = { fg = c.fg, italic = true },

      -- Diff
      DiffAdd = { bg = tint(c.green) },
      DiffChange = { bg = tint(c.blue) },
      DiffDelete = { bg = tint(c.red) },
      DiffText = { bg = blur and "NONE" or blend(c.blue, c.bg, 0.35) },

      -- Git
      diffAdded = { fg = c.green },
      diffChanged = { fg = c.yellow },
      diffRemoved = { fg = c.red },
      GitSignsAdd = { fg = c.green },
      GitSignsChange = { fg = c.yellow },
      GitSignsDelete = { fg = c.red },
      BareGitAdd = { fg = c.green, bold = true },
      BareGitChange = { fg = c.yellow, bold = true },
      BareGitDelete = { fg = c.red, bold = true },
      BareGitUntracked = { fg = c.cyan },
      BareGitRenamed = { fg = c.purple },
      BareGitIgnored = { fg = c.fg_muted, italic = true },

      -- File manager
      BareFilesDir = { link = "Directory" },
      BareFilesFile = { link = "Normal" },
      BareFilesHidden = { link = "Comment" },
    }

    for group, hl_opts in pairs(highlights) do
      vim.api.nvim_set_hl(0, group, hl_opts)
    end
  end

  function theme.toggle_blur()
    theme.config.blur = not theme.config.blur
    theme.setup()
  end

  return theme
end

return M
