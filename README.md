# Neovim Configuration

Personal Neovim configuration based on LazyVim.

## Structure

- `init.lua` — Entry point
- `lazyvim.json` / `lazy-lock.json` — LazyVim configuration and pinned plugin versions
- `lua/config/` — LazyVim options, keymaps, autocmds, and plugin manager setup
- `lua/core/` — Core editor options, keymaps, autocmds, and lazy setup
- `lua/plugins/` — Plugin specifications and overrides (LSP, Treesitter, DAP, Lualine, Snacks, etc.)

## Setup

Clone this repository into `~/.config/nvim`:

```sh
git clone https://github.com/Ctrlm0nster/nvim.git ~/.config/nvim
```

Launch Neovim (`nvim`) and `lazy.nvim` will automatically install the configured plugins.
