# bare.min
A collection of minimal, modular Neovim Lua plugins.

```lua
vim.pack.add({ "https://github.com/h-jangra/bare.min" })

vim.cmd.colorscheme("tokyonight")

require("bare")
```

Switch themes with `:colorscheme` (`tokyonight`, `catppuccin`, `rosepine`, `nord`, `dracula`). Statusline, winbar tabs, git signs, and file-manager highlights follow the selected palette. Toggle transparency with the theme's `toggle_blur()`.

Load individual modules:
```lua
require("bare.lsp")
```

## Requirements
- Neovim 0.13+
- Optional: `wl-paste` or `xclip` for image pasting
- Optional: preview tools required by `bare.preview`

## Features

| Module          | Description                                                                                    |
| ---             | ---                                                                                            |
| `bare.buffer`   | Enhanced buffer management with interactive winbar tabline.                                    |
| `bare.cmp`      | Fast native completion using LSP setup.                                                        |
| `bare.filetree` | Tree-style file explorer with create/rename/delete/copy/paste, marks and undo.                  |
| `bare.floaterm` | Toggleable lightweight floating terminal.                                                      |
| `bare.fzf`      | Fuzzy file finder and live grep powered by fzf and ripgrep.                                    |
| `bare.dir`      | Extends built-in directory listings with file/dir icons (DirReadPost + extmarks).              |
| `bare.git`      | Lightweight Git status indicators, hunk navigation, inline preview, and revert.                |
| `bare.hints`    | Interactive keybinding hints popup (which-key / clue style).                                   |
| `bare.img`      | Paste and delete clipboard images in Markdown and Typst files.                                 |
| `bare.lsp`      | Native LSP client setup, symbol pickers, code actions, and formatting.                         |
| `bare.marks`    | Sign column indicators and floating viewer for buffer/global marks.                            |
| `bare.finder`   | Wildmenu command line autocomplete and file/help finders.                                      |
| `bare.notify`   | Floating notification popups and persistent notification history viewer.                       |
| `bare.pairs`    | Automatic bracket and quote pairing with smart backspace and deletion.                         |
| `bare.present`  | Presentation mode with dimmed non-focused code blocks.                                         |
| `bare.preview`  | Buffer-local preview for Typst, Markdown, and HTML documents (`after/ftplugin/`).              |
| `bare.status`   | Ultra-clean minimal status line.                                                               |
| `bare.surround` | Add, change, and delete surrounding pairs (`()`, `{}`, `[]`, `""`, `''`, ` `` `).              |
| `themes.*`      | Minimal modular colorschemes (Tokyo Night, Catppuccin, Rose Pine, Nord, Dracula) with optional blur.            |
