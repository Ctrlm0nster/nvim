# Neovim Configuration Conventions

## Keybindings
- Keep core/native Neovim keybindings (navigation, splits, buffers, clipboard, native commenting, `vim.diagnostic`, built-in runners, etc.) in `lua/core/keymaps.lua`.
- Keep all plugin-specific keybindings inside their respective plugin specification files under `lua/plugins/*.lua` (e.g., via `keys = { ... }` or the plugin's `config` function). Do not add plugin-specific keybindings to `lua/core/keymaps.lua`.
