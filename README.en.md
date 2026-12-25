# NeoVimore

> Less is more.

English quick reference. The Chinese [README](README.md) and the interactive
tutorials in `tutor/` are the canonical documentation.

NeoVimore is a modular Lua configuration for Neovim 0.11+. No plugin manager:
it uses Neovim built-ins only (built-in LSP, floating windows, terminal,
timers, vim.system). All runtime messages, menu labels and keymap descriptions
are in English.

## Install

```bash
# copy config and write author/email to lua/vimore/user.lua
./setup.sh

# symlink the repo instead (use VIMORE_AUTHOR / VIMORE_EMAIL env vars)
./setup.sh --link

./setup.sh --uninstall
./setup.sh --no-backup  # no .bak files
./setup.sh -y           # assume yes (use env vars for author/email)
./setup.sh --version
./setup.sh --help
```

Manual: `git clone ... ~/.config/nvim`. Run `:checkhealth vimore` afterwards.

## Key mappings

| Keys | Action |
|---|---|
| `<Space>` | Leader menu (floating which-key style) |
| `Ctrl-s` | Save (stays in Insert mode) |
| `Ctrl-h/j/k/l` | Move between windows |
| `Alt-Left/Right` | Previous / next tab |
| `Ctrl-x` (Visual) | Cut selection to system clipboard |
| `F2` | Toggle paste mode |
| `F3` / `F4` | File explorer / vertical file explorer |
| `F5` / `F6` | Run / debug current file in terminal |
| `F7` | Toggle line wrap (documents never show the `↪` break marker) |
| `F8` / `F10` | Async code check / format |
| `F9` | Basic indent (`gg=G`) |

Indentation: 2 spaces for Web/config/scripts, 4 for systems languages,
Go uses tabs displayed at 4, Makefile tabs at 8; 6 is not a base width.
| `gd` / `gD` / `K` | LSP definition / declaration / hover |
| `gr` / `gi` / `<C-k>` | LSP references / implementation / signature help |
| `<C-x><C-o>` | Manually open the completion menu |
| `<Leader>li` / `<Leader>lr` | Toggle inlay hints / run code lens |
| `]d` / `[d` | Next / previous diagnostic |

LSP extras: document highlight under cursor, inlay hints hidden in Insert mode,
E/W/I/H diagnostic signs with diagnostic counts in the statusline (inline virtual
text is off by default to avoid flicker; `SPC l e` shows details), fuzzy
completion, LSP snippets via `vim.snippet`, and blue operators (including C
pointers `*`).

`SPC F` scans recursively with `rg --files` (excluding hidden/cache directories),
falling back to `git ls-files` / bounded `find`, and opens an embedded fzf window.

Menu: `SPC w` Write, `SPC c` Maintain (`SPC l I` generates `.clangd` for C/C++) (check / keymaps / Treesitter toggle / reload / tutorial /
checkhealth), `SPC b` Brackets, `SPC s` Sort / clean, `SPC t` Window,
`SPC z` View, `SPC g` Git, `SPC l` LSP, `SPC /` toggle comment, `SPC ?` tutorial, `SPC F` find file (falls back to netrw).

Bracket handling:
- Empty `()` `[]` `{}`: Enter splits into three lines, cursor stays in Insert;
  no `<C-o>`, so LSP diagnostic labels do not flicker.
- At the end of a container: Enter moves the closing bracket to the next line.

Trailing whitespace is shown as a dim `·` and stripped on save (Markdown /
diff / gitcommit excluded). Terminal and nofile buffers never show it.

## Commands

- `:VimoreMenu` / `:VimoreKeys` — menu / keymap overview
- `:checkhealth vimore` — environment check (uses Neovim's standard health output)
- `:VimMaze` — maze game loaded from the repo root

## Options

Set before `require('vimore...')`:

```lua
vim.g.author = 'Your Name'
vim.g.email = 'you@example.com'
vim.g.vimore_autochdir = false
vim.g.vimore_strip_whitespace = true
vim.g.vimore_show_extra_whitespace = true
vim.g.vimore_menu_timeout = 3000
vim.g.vimore_auto_treesitter = true -- false disables auto Treesitter
vim.g.vimore_use_fzf = true -- false uses the built-in fuzzy finder
vim.g.vimore_finder_max_depth = 0 -- >0 caps SPC F recursion depth (0 = unlimited)
vim.g.vimore_diagnostic_virtual_text = false -- true shows current-line inline diagnostics
vim.g.vimore_clangd_full = false -- true enables clang-tidy / background index / IWYU
vim.g.vimore_completion_all_keys = true -- false = only trigger on . ' " etc.
vim.g.vimore_hide_diagnostics_in_insert = false -- true hides diagnostics in Insert
```

Treesitter highlighting is optional: run `:lua vim.treesitter.start()` if your
environment ships compatible parsers.

## License

GPL-3.0, see [LICENSE](LICENSE).
