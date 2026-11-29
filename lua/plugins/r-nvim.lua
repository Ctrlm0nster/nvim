return {
    "R-nvim/R.nvim",
    lazy = false,
    init = function()
        local user = vim.env.USER or "user"
        vim.fn.mkdir("/dev/shm/R.nvim-" .. user, "p")
    end,
    config = function()
        -- Smart sender: if R is ready, send immediately; if not, trigger startup in Quadrant 3 and send when ready
        local send_timer = nil
        local pending_send_mode = nil

        local function smart_send(mode)
            if vim.g.R_Nvim_status == 7 then
                if mode == "v" then
                    require("r.send").selection(false)
                else
                    require("r.send").line("move")
                end
                return
            end

            pending_send_mode = mode

            -- Ensure 3-quadrant layout is open
            if _G.RLayout and not _G.RLayout.is_layout_open() then
                _G.RLayout.open_layout()
            elseif _G.RLayout and _G.RLayout.ensure_r_console then
                _G.RLayout.ensure_r_console()
            elseif vim.g.R_Nvim_status == 3 then
                pcall(function() require("r.run").start_R("R") end)
            end

            if send_timer then
                return
            end

            vim.notify("Starting R session in Quadrant 3... Code will send as soon as R is connected.", vim.log.levels.INFO, { title = "R.nvim" })

            local attempts = 0
            local uv = vim.uv or vim.loop
            send_timer = uv.new_timer()
            if send_timer then
                send_timer:start(100, 150, vim.schedule_wrap(function()
                    attempts = attempts + 1
                    if vim.g.R_Nvim_status == 7 then
                        if send_timer then
                            send_timer:stop()
                            send_timer:close()
                            send_timer = nil
                        end
                        local m = pending_send_mode or "n"
                        pending_send_mode = nil
                        if m == "v" then
                            require("r.send").selection(false)
                        else
                            require("r.send").line("move")
                        end
                        vim.notify("R is connected. Code sent!", vim.log.levels.INFO, { title = "R.nvim" })
                        return
                    end

                    if attempts > 300 then
                        if send_timer then
                            send_timer:stop()
                            send_timer:close()
                            send_timer = nil
                        end
                        pending_send_mode = nil
                        vim.notify("Timed out waiting for R to be ready.", vim.log.levels.WARN, { title = "R.nvim" })
                    end
                end))
            end
        end

        -- Create a table with the options to be passed to setup()
        local opts = {
            R_args = {"--quiet", "--no-save"},
            setwd = "nvim",
            hook = {
                on_filetype = function()
                    -- Automatically switch Neovim cwd to .Rproj directory if found
                    local rproj = require("r.rproj").find()
                    if rproj then
                        vim.cmd.cd(vim.fs.dirname(rproj))
                    end

                    -- Keymaps local to buffers supported by R.nvim
                    vim.keymap.set("n", "<Enter>", function() smart_send("n") end, { buffer = 0, desc = "R: Send Line" })
                    vim.keymap.set("v", "<Enter>", function() smart_send("v") end, { buffer = 0, desc = "R: Send Selection" })
                    vim.keymap.set("n", "<leader>rf", function()
                        if _G.RLayout and not _G.RLayout.is_layout_open() then
                            _G.RLayout.open_layout()
                        elseif _G.RLayout and _G.RLayout.ensure_r_console then
                            _G.RLayout.ensure_r_console()
                        else
                            pcall(function() require("r.run").start_R("R") end)
                        end
                    end, { buffer = 0, desc = "R: Start R Session" })
                    vim.keymap.set({ "n", "v" }, "<leader>vd", "<Cmd>lua require('r.run').action('viewobj')<CR>", { buffer = 0, desc = "R: View object in VisiData" })

                    if _G.RLayout and _G.RLayout.is_layout_open() then
                        _G.RLayout.ensure_r_console()
                    end
                end,
                after_R_start = function()
                    local rproj = require("r.rproj").find()
                    if rproj then
                        local root = vim.fs.dirname(rproj)
                        require("r.send").cmd('setwd("' .. root .. '")')
                    end
                    if _G.RLayout and _G.RLayout.on_r_started then
                        _G.RLayout.on_r_started()
                    elseif _G.RStudioLayout and _G.RStudioLayout.on_r_started then
                        _G.RStudioLayout.on_r_started()
                    end
                end,
            },
            -- Window layout settings
            auto_start = "no",       -- Layout handles starting R directly in Quadrant 3
            objbr_auto_start = false,
            rconsole_width = 0,
            rconsole_height = 0,
            nvimpager = "no",        -- Disable separate doc split to prevent layout distortion
            user_maps_only = true,   -- Strip bloated default keybindings
            esc_term = false,        -- Do not set buffer-local <Esc> in terminal so Alt/Meta keys are not intercepted
            disable_cmds = {
                "RClearConsole",
                "RCustomStart",
                "RSPlot",
                "RSaveClose",
                "RObjectBrowser",
                "ROpenLists",
                "ROpenDF",
            },
            view_df = {
                open_app = ":VisiData %s",
                how = "custom",
                csv_sep = "\t",
                n_lines = 0,
            },
        }
        require("r").setup(opts)
    end,
}
