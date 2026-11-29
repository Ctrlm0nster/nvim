# Neovim Configuration

A modular, `lazy.nvim`-powered Neovim configuration focused on fast startup, clean defaults, and full IDE capabilities for systems, data science, and general development.

## Features

- **Plugin Management** — Bootstrapped with [`lazy.nvim`](https://github.com/folke/lazy.nvim) and pinned dependencies in `lazy-lock.json`
- **LSP, Completion & Debugging** — Language server setup (`lsp.lua`), autocompletion (`autocompletion.lua`), autoformatting (`autoformatting.lua`), Treesitter syntax highlighting (`treesitter.lua`), and DAP debugging (`dap.lua`)
- **UI & Navigation** — Statusline (`lualine.lua`), winbar breadcrumbs (`dropbar.lua`), keybinding hints (`whichkey.lua`), color previews (`colorizer.lua`), and `snacks.nvim` (explorer, picker, indent guides, notifier, terminal, scroll)
- **Editing & Git** — Auto-pairs (`autopair.lua`), inline Git signs (`gitsign.lua`), and Markdown preview (`markdown-preview.lua`)
- **Domain Tooling** — R / RStudio integration (`r-nvim.lua`, `rstudio.lua`), VisiData (`visidata.lua`), and assembly inspection (`splitasm.lua`)

## Prerequisites

- **Neovim** (0.10+ recommended)
- **Git**
- **A [Nerd Font](https://www.nerdfonts.com/)** (configured via `vim.g.have_nerd_font = true`)
- **ripgrep** & **fd** (for `snacks.nvim` file/text picking)
- A C compiler (`gcc` / `clang`) for Treesitter parsers

## Structure

```text
~/.config/nvim/
├── init.lua                # Entry point (loads core options, keymaps, autocmds, lazy)
├── lazy-lock.json          # Locked plugin versions
├── lazyvim.json            # LazyVim metadata
└── lua/
    ├── config/             # Additional options, keymaps, autocmds, and lazy config
    ├── core/               # Core editor options, keymaps, autocmds, and lazy.nvim bootstrap
    └── plugins/            # Modular plugin specifications
```

## Installation

1. Back up your existing Neovim configuration (if any):

   ```sh
   mv ~/.config/nvim ~/.config/nvim.bak
   ```

2. Clone this repository:

   ```sh
   git clone https://github.com/Ctrlm0nster/nvim.git ~/.config/nvim
   ```

3. Start Neovim:

   ```sh
   nvim
   ```

   `lazy.nvim` will automatically bootstrap itself and install all plugins on first launch.

## Leader Keys

- **Leader:** `<Space>`
- **Local Leader:** `\`
