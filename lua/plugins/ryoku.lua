-- Ryoku / Matugen Theme Controller for Neovim (TokyoNight base)
--
-- Features:
-- 1. Real-time live palette sync with Matugen (~/.cache/ryoku/colors.json) via libuv fs_event
-- 2. Full Material 3 token mapping into TokyoNight syntax and UI highlights
-- 3. Independent control: toggle Matugen sync on/off anytime with :MatugenToggle / <leader>tm
-- 4. Transparent background support: :TransparentToggle / <leader>tt
-- 5. Dynamic Lualine statusline synchronization
-- 6. Persistent state in ~/.local/state/nvim/matugen_theme.json

local uv = vim.uv or vim.loop
local COLORS = vim.fn.expand("~/.cache/ryoku/colors.json")
local STATE_FILE = vim.fn.stdpath("state") .. "/matugen_theme.json"

local state = {
  sync_enabled = true,
  transparent = true,
  style = "night",
}

-- Load persisted user preferences if they exist
local function load_state()
  local f = io.open(STATE_FILE, "r")
  if f then
    local content = f:read("*a")
    f:close()
    local ok, parsed = pcall(vim.json.decode, content)
    if ok and type(parsed) == "table" then
      if parsed.sync_enabled ~= nil then
        state.sync_enabled = parsed.sync_enabled
      end
      if parsed.transparent ~= nil then
        state.transparent = parsed.transparent
      end
      if parsed.style ~= nil then
        state.style = parsed.style
      end
    end
  end
end

-- Save user preferences
local function save_state()
  pcall(function()
    local f = io.open(STATE_FILE, "w")
    if f then
      f:write(vim.json.encode(state))
      f:close()
    end
  end)
end

-- Read Matugen palette from cache
local function read_palette()
  local f = io.open(COLORS, "r")
  if not f then
    return nil
  end
  local raw = f:read("*a")
  f:close()
  local ok, p = pcall(vim.json.decode, raw)
  if not ok or type(p) ~= "table" or not p.color0 then
    return nil
  end
  return p
end

-- Tint TokyoNight colors table with Matugen colors
local function tint(c)
  if not state.sync_enabled then
    -- Independent control: keep stock TokyoNight colors untouched
    return
  end

  local p = read_palette()
  if not p then
    return
  end

  -- Base surfaces & backgrounds
  c.bg = p.background or p.color0
  c.bg_dark = p.surfaceContainerLowest or p.color0
  c.bg_float = p.surfaceContainerLow or p.color0
  c.bg_popup = p.surfaceContainer or p.color0
  c.bg_sidebar = p.surfaceContainerLow or p.color0
  c.bg_statusline = p.surfaceContainer or p.color0
  c.bg_highlight = p.surfaceContainerHigh or p.color8

  -- Foregrounds & text
  c.fg = p.foreground or p.color7
  c.fg_dark = p.onSurfaceVariant or p.color8
  c.fg_gutter = p.outline or p.color8
  c.comment = p.outline or p.color8

  -- Accents & syntax
  c.blue = p.primary or p.color4
  c.cyan = p.secondary or p.color6
  c.purple = p.tertiary or p.color5
  c.magenta = p.tertiary or p.color5
  c.red = p.error or p.color1
  c.green = p.color2
  c.yellow = p.color3
  c.teal = p.color6
  c.orange = p.color3
  c.border = p.outlineVariant or p.outline or p.color8
end

-- Configure highlights (including transparent background adjustments)
local function setup_highlights(hl, c)
  if state.transparent then
    hl.Normal = { bg = "NONE", fg = hl.Normal.fg or c.fg }
    hl.NormalNC = { bg = "NONE", fg = hl.NormalNC.fg or c.fg_dark }
    hl.NormalFloat = { bg = "NONE", fg = hl.NormalFloat.fg or c.fg }
    hl.FloatBorder = { bg = "NONE", fg = c.border or c.blue }
    hl.SignColumn = { bg = "NONE" }
    hl.LineNr = { bg = "NONE", fg = hl.LineNr.fg }
    hl.CursorLineNr = { bg = "NONE", fg = hl.CursorLineNr.fg or c.blue }
    hl.FoldColumn = { bg = "NONE" }
  end
end

-- Apply / reload theme cleanly
local function apply_theme()
  local ok, tn = pcall(require, "tokyonight")
  if not ok then
    return
  end

  tn.setup({
    style = state.style,
    transparent = state.transparent,
    styles = {
      sidebars = state.transparent and "transparent" or "dark",
      floats = state.transparent and "transparent" or "dark",
    },
    on_colors = tint,
    on_highlights = setup_highlights,
  })

  pcall(vim.cmd.colorscheme, "tokyonight-" .. state.style)

  -- Refresh lualine if active
  pcall(function()
    local ll = require("lualine")
    ll.setup(ll.get_config())
    ll.refresh()
  end)
end

-- Live file watcher for real-time Matugen updates
local fs_handle = nil
local debounce_timer = nil

local function stop_watcher()
  if fs_handle then
    pcall(function()
      fs_handle:stop()
      fs_handle:close()
    end)
    fs_handle = nil
  end
  if debounce_timer then
    pcall(function()
      debounce_timer:stop()
      debounce_timer:close()
    end)
    debounce_timer = nil
  end
end

local function start_watcher()
  stop_watcher()

  if not state.sync_enabled then
    return
  end

  if vim.fn.filereadable(COLORS) ~= 1 then
    return
  end

  fs_handle = uv.new_fs_event()
  if not fs_handle then
    return
  end

  fs_handle:start(
    COLORS,
    {},
    vim.schedule_wrap(function(err, filename, events)
      if err then
        return
      end

      -- If file was re-created/renamed by an atomic write, re-arm watcher
      if events and events.rename then
        vim.defer_fn(function()
          if state.sync_enabled then
            start_watcher()
          end
        end, 100)
      end

      if debounce_timer then
        debounce_timer:stop()
        debounce_timer:close()
      end
      debounce_timer = uv.new_timer()
      if debounce_timer then
        debounce_timer:start(
          50,
          0,
          vim.schedule_wrap(function()
            if debounce_timer then
              debounce_timer:stop()
              debounce_timer:close()
              debounce_timer = nil
            end
            if state.sync_enabled then
              apply_theme()
            end
          end)
        )
      end
    end)
  )
end

return {
  {
    "folke/tokyonight.nvim",
    priority = 1000,
    lazy = false,
    opts = function()
      load_state()
      return {
        style = state.style,
        transparent = state.transparent,
        styles = {
          sidebars = state.transparent and "transparent" or "dark",
          floats = state.transparent and "transparent" or "dark",
        },
        on_colors = tint,
        on_highlights = setup_highlights,
      }
    end,
    config = function(_, opts)
      load_state()
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme("tokyonight-" .. state.style)

      -- Register User Commands for Independent Control
      vim.api.nvim_create_user_command("MatugenToggle", function()
        state.sync_enabled = not state.sync_enabled
        save_state()
        if state.sync_enabled then
          start_watcher()
          apply_theme()
          vim.notify("Matugen wallpaper palette sync ENABLED", vim.log.levels.INFO, { title = "Theme" })
        else
          stop_watcher()
          apply_theme()
          vim.notify("Matugen sync DISABLED (pure TokyoNight)", vim.log.levels.INFO, { title = "Theme" })
        end
      end, { desc = "Toggle Matugen wallpaper palette synchronization" })

      vim.api.nvim_create_user_command("TransparentToggle", function()
        state.transparent = not state.transparent
        save_state()
        apply_theme()
        vim.notify("Transparency " .. (state.transparent and "ENABLED" or "DISABLED"), vim.log.levels.INFO, { title = "Theme" })
      end, { desc = "Toggle background transparency" })

      vim.api.nvim_create_user_command("TokyoNightStyle", function(cmd_opts)
        local s = (cmd_opts.args or ""):lower():match("^%s*(.-)%s*$")
        if s == "night" or s == "storm" or s == "moon" or s == "day" then
          state.style = s
          save_state()
          apply_theme()
          vim.notify("TokyoNight style set to: " .. s, vim.log.levels.INFO, { title = "Theme" })
        else
          vim.notify("Invalid style. Choose: night, storm, moon, day", vim.log.levels.WARN, { title = "Theme" })
        end
      end, {
        nargs = 1,
        complete = function()
          return { "night", "storm", "moon", "day" }
        end,
        desc = "Switch TokyoNight style variant",
      })

      vim.api.nvim_create_user_command("MatugenSync", function(cmd_opts)
        local arg = (cmd_opts.args or ""):lower():match("^%s*(.-)%s*$")
        if arg == "on" or arg == "enable" then
          state.sync_enabled = true
          save_state()
          start_watcher()
          apply_theme()
          vim.notify("Matugen sync ENABLED", vim.log.levels.INFO, { title = "Theme" })
        elseif arg == "off" or arg == "disable" then
          state.sync_enabled = false
          save_state()
          stop_watcher()
          apply_theme()
          vim.notify("Matugen sync DISABLED", vim.log.levels.INFO, { title = "Theme" })
        elseif arg == "reload" then
          apply_theme()
          vim.notify("Matugen palette reloaded", vim.log.levels.INFO, { title = "Theme" })
        elseif arg == "status" then
          local msg = string.format("Sync: %s | Transparent: %s | Style: %s",
            state.sync_enabled and "ON" or "OFF",
            state.transparent and "ON" or "OFF",
            state.style)
          vim.notify(msg, vim.log.levels.INFO, { title = "Theme Status" })
        else
          vim.cmd("MatugenToggle")
        end
      end, {
        nargs = "?",
        complete = function()
          return { "toggle", "on", "off", "reload", "status" }
        end,
        desc = "Control Matugen theme synchronization",
      })

      -- Keymaps under <leader>t (Toggle)
      vim.keymap.set("n", "<leader>tm", "<cmd>MatugenToggle<CR>", { desc = "Toggle Matugen Theme Sync" })
      vim.keymap.set("n", "<leader>tt", "<cmd>TransparentToggle<CR>", { desc = "Toggle Background Transparency" })

      -- Real-time fs watcher
      start_watcher()

      -- Safeguard focus-gained autocmd
      local seen_mtime = (uv.fs_stat(COLORS) or {}).mtime
      vim.api.nvim_create_autocmd("FocusGained", {
        callback = function()
          if not state.sync_enabled then
            return
          end
          local st = uv.fs_stat(COLORS)
          if not st then
            return
          end
          if seen_mtime and st.mtime.sec == seen_mtime.sec and st.mtime.nsec == seen_mtime.nsec then
            return
          end
          seen_mtime = st.mtime
          apply_theme()
        end,
      })
    end,
  },
}
