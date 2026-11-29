local function open_visidata(filepath)
	if filepath == "" then
		filepath = nil
	end

	if _G.RLayout and _G.RLayout.open_visidata then
		_G.RLayout.open_visidata(filepath)
		return
	elseif _G.RStudioLayout and _G.RStudioLayout.open_visidata then
		_G.RStudioLayout.open_visidata(filepath)
		return
	end

	filepath = filepath or vim.api.nvim_buf_get_name(0)
	if not filepath or filepath == "" then
		vim.notify("No file to open in VisiData", vim.log.levels.WARN)
		return
	end
	if vim.fn.filereadable(filepath) == 0 then
		vim.notify("File does not exist: " .. filepath, vim.log.levels.ERROR)
		return
	end

	local has_snacks, snacks = pcall(require, "snacks")
	if has_snacks and snacks.terminal then
		snacks.terminal("vd " .. vim.fn.shellescape(filepath), {
			win = {
				position = "float",
				border = "rounded",
				width = 0.95,
				height = 0.95,
			},
			interactive = true,
		})
	else
		vim.cmd("tabnew | terminal vd " .. vim.fn.shellescape(filepath))
		vim.cmd("startinsert")
	end
end

_G.open_visidata = open_visidata

return {
	{
		"folke/snacks.nvim",
		init = function()
			-- Global commands :VisiData and :VD with file-path completion
			vim.api.nvim_create_user_command("VisiData", function(cmd_opts)
				local path = cmd_opts.args ~= "" and cmd_opts.args or nil
				open_visidata(path)
			end, { nargs = "?", complete = "file", desc = "Open file in VisiData" })

			vim.api.nvim_create_user_command("VD", function(cmd_opts)
				local path = cmd_opts.args ~= "" and cmd_opts.args or nil
				open_visidata(path)
			end, { nargs = "?", complete = "file", desc = "Open file in VisiData" })

			-- Global Keymap to open current file in VisiData
			vim.keymap.set("n", "<leader>vd", function()
				open_visidata()
			end, { desc = "VisiData: Open current file" })

			-- Auto-open binary spreadsheet/database files in VisiData
			vim.api.nvim_create_autocmd("BufReadCmd", {
				pattern = { "*.xlsx", "*.xls", "*.sqlite", "*.sqlite3", "*.db", "*.parquet" },
				callback = function(args)
					vim.schedule(function()
						pcall(function()
							vim.cmd("bdelete!")
						end)
						open_visidata(args.file)
					end)
				end,
			})
		end,
	},
}
