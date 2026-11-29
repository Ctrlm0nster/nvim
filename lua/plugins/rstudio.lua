local M = {}

local state = {
	wins = {
		source = nil,
		visidata = nil,
		console = nil,
	},
	bufs = {
		visidata = nil,
		standby = nil,
		r_standby = nil,
	},
	is_zoomed = false,
	active_dataset = nil,
}

local function is_valid(win)
	return win ~= nil and type(win) == "number" and vim.api.nvim_win_is_valid(win)
end

local function is_buf_valid(buf)
	return buf ~= nil and type(buf) == "number" and vim.api.nvim_buf_is_valid(buf)
end

-- Resolve the Source Editor window (Quadrant 1: Full vertical height, Left half)
local function get_source_win()
	if is_valid(state.wins.source) then
		return state.wins.source
	end
	local cur = vim.api.nvim_get_current_win()
	if cur ~= state.wins.visidata and cur ~= state.wins.console then
		state.wins.source = cur
		return cur
	end
	for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if w ~= state.wins.visidata and w ~= state.wins.console then
			state.wins.source = w
			return w
		end
	end
	return cur
end

-- Standby buffer for Quadrant 2 when no active VisiData dataset is running
local function get_or_create_standby_buf()
	if is_buf_valid(state.bufs.standby) then
		return state.bufs.standby
	end

	local buf = vim.api.nvim_create_buf(false, true)
	vim.bo[buf].buftype = "nofile"
	vim.bo[buf].filetype = "markdown"
	vim.bo[buf].bufhidden = "hide"
	vim.api.nvim_buf_set_name(buf, "[VisiData Viewer]")
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
		"# VisiData Viewer (Quadrant 2)",
		"",
		"Status: Ready",
		"",
		"### Quick Controls",
		"- `<leader>vd` : Inspect R dataframe object under cursor",
		"- `:VisiData <path>` : Open any CSV, TSV, Parquet, or Excel dataset",
		"- `<A-2>` or `<leader>r2` : Focus VisiData viewer",
		"- `<A-0>` or `<leader>rs` : Toggle 3-quadrant layout",
		"- `<leader>rz` : Zoom / restore Source Editor full screen",
	})
	state.bufs.standby = buf
	return buf
end

-- Standby buffer for Quadrant 3 when R is starting
local function get_or_create_r_standby_buf()
	if is_buf_valid(state.bufs.r_standby) then
		return state.bufs.r_standby
	end

	local buf = vim.api.nvim_create_buf(false, true)
	vim.bo[buf].buftype = "nofile"
	vim.bo[buf].filetype = "markdown"
	vim.bo[buf].bufhidden = "hide"
	vim.api.nvim_buf_set_name(buf, "[R Console]")
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
		"# R Console (Quadrant 3)",
		"",
		"Status: Connecting to R session...",
		"",
		"- Starting R interactive process...",
		"- The live R prompt (>) will appear here momentarily.",
	})
	state.bufs.r_standby = buf
	return buf
end

-- Fetch R Console terminal buffer (Quadrant 3)
local function get_console_buf()
	local ok, r_term = pcall(require, "r.term.builtin")
	local cbuf = ok and r_term.get_buf_nr and r_term.get_buf_nr()
	if is_buf_valid(cbuf) then
		return cbuf
	end
	return nil
end

-- Apply robust quadrant navigation keymaps to terminal buffers
local function setup_terminal_keymaps(buf)
	if not is_buf_valid(buf) then
		return
	end
	local bopts = { buffer = buf, silent = true, nowait = true }

	-- In terminal mode: exit to Normal mode via native <C-\><C-n> then focus target quadrant
	vim.keymap.set("t", "<A-1>", "<C-\\><C-n><Cmd>lua _G.RLayout.focus_source()<CR>", bopts)
	vim.keymap.set("t", "<M-1>", "<C-\\><C-n><Cmd>lua _G.RLayout.focus_source()<CR>", bopts)
	vim.keymap.set("t", "<A-2>", "<C-\\><C-n><Cmd>lua _G.RLayout.focus_visidata()<CR>", bopts)
	vim.keymap.set("t", "<M-2>", "<C-\\><C-n><Cmd>lua _G.RLayout.focus_visidata()<CR>", bopts)
	vim.keymap.set("t", "<A-3>", "<C-\\><C-n><Cmd>lua _G.RLayout.focus_console()<CR>", bopts)
	vim.keymap.set("t", "<M-3>", "<C-\\><C-n><Cmd>lua _G.RLayout.focus_console()<CR>", bopts)
	vim.keymap.set("t", "<A-0>", "<C-\\><C-n><Cmd>lua _G.RLayout.toggle_layout()<CR>", bopts)
	vim.keymap.set("t", "<M-0>", "<C-\\><C-n><Cmd>lua _G.RLayout.toggle_layout()<CR>", bopts)

	-- Double escape exits terminal mode without swallowing single Alt/Esc sequences
	vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { buffer = buf, silent = true })
end

M.setup_terminal_keymaps = setup_terminal_keymaps

-- Automatically attach terminal keymaps to any terminal buffer opened in Neovim
vim.api.nvim_create_autocmd("TermOpen", {
	group = vim.api.nvim_create_augroup("RLayoutTermOpen", { clear = true }),
	callback = function(args)
		setup_terminal_keymaps(args.buf)
	end,
})

-- Attach console buffer to window and clean up any rogue splits
local function attach_console_to_win(win, cbuf, keep_focus)
	if not is_valid(win) or not is_buf_valid(cbuf) then
		return
	end
	vim.api.nvim_win_set_buf(win, cbuf)
	setup_terminal_keymaps(cbuf)

	-- Close any rogue window created by R.nvim split_window
	for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if w ~= win and (w ~= state.wins.source and w ~= state.wins.visidata) then
			pcall(vim.api.nvim_win_close, w, false)
		end
	end

	if not state.is_zoomed then
		vim.cmd("wincmd =")
	end
	if is_valid(keep_focus) then
		vim.api.nvim_set_current_win(keep_focus)
	end
end

-- Start R interactive session via R.nvim properly
function M.start_r_session()
	local cbuf = get_console_buf()
	if cbuf then
		return true
	end

	if vim.g.R_Nvim_status and vim.g.R_Nvim_status >= 6 then
		return true
	end

	local src = get_source_win()
	if is_valid(src) then
		local sbuf = vim.api.nvim_win_get_buf(src)
		local sft = vim.bo[sbuf].filetype
		if sft == "r" or sft == "rmd" or sft == "quarto" or sft == "rnoweb" then
			if vim.g.R_Nvim_status == 3 then
				vim.api.nvim_win_call(src, function()
					require("r.edit").buf_enter()
					pcall(function() require("r.run").start_R("R") end)
				end)
				return true
			end

			pcall(function()
				vim.api.nvim_win_call(src, function()
					require("r.server").check_nvimcom_version()
				end)
			end)
			return false
		end
	end

	if vim.g.R_Nvim_status == 3 then
		pcall(function() require("r.run").start_R("R") end)
		return true
	end

	pcall(function()
		require("r.server").check_nvimcom_version()
	end)
	return false
end

local console_poll_timer = nil

-- Ensure R is started and attach active console into target_win
function M.ensure_r_console(target_win, keep_focus)
	target_win = target_win or state.wins.console
	if not is_valid(target_win) then
		return
	end

	local cbuf = get_console_buf()
	if cbuf then
		attach_console_to_win(target_win, cbuf, keep_focus)
		return
	end

	-- Place standby buffer while starting
	vim.api.nvim_win_set_buf(target_win, get_or_create_r_standby_buf())

	M.start_r_session()

	if console_poll_timer then
		pcall(function()
			console_poll_timer:stop()
			console_poll_timer:close()
		end)
		console_poll_timer = nil
	end

	local attempts = 0
	local uv = vim.uv or vim.loop
	console_poll_timer = uv.new_timer()
	if console_poll_timer then
		console_poll_timer:start(50, 150, vim.schedule_wrap(function()
			attempts = attempts + 1

			if vim.g.R_Nvim_status == 3 then
				M.start_r_session()
			end

			local active_cbuf = get_console_buf()
			if active_cbuf and is_valid(state.wins.console) then
				if console_poll_timer then
					console_poll_timer:stop()
					console_poll_timer:close()
					console_poll_timer = nil
				end
				attach_console_to_win(state.wins.console, active_cbuf, keep_focus)
				return
			end

			if not is_valid(state.wins.console) or attempts > 600 then
				if console_poll_timer then
					console_poll_timer:stop()
					console_poll_timer:close()
					console_poll_timer = nil
				end
			end
		end))
	end
end

local ensure_r_console = M.ensure_r_console

function M.is_layout_open()
	return is_valid(state.wins.visidata) and is_valid(state.wins.console)
end

-- Open the 3-Quadrant Layout
function M.open_layout()
	local src = get_source_win()
	vim.api.nvim_set_current_win(src)

	-- Pre-clean dangling auxiliary windows if any exist from a partial closure
	if is_valid(state.wins.visidata) then
		pcall(vim.api.nvim_win_close, state.wins.visidata, false)
		state.wins.visidata = nil
	end
	if is_valid(state.wins.console) then
		pcall(vim.api.nvim_win_close, state.wins.console, false)
		state.wins.console = nil
	end

	-- 1. Create right column (50% width)
	vim.cmd("botright vsplit")
	state.wins.visidata = vim.api.nvim_get_current_win()

	-- 2. Divide right column into Top (VisiData) and Bottom (R Console)
	vim.cmd("belowright split")
	state.wins.console = vim.api.nvim_get_current_win()

	-- 3. Setup VisiData in Top-Right (Quadrant 2)
	if state.active_dataset and vim.fn.filereadable(state.active_dataset) == 1 then
		vim.api.nvim_set_current_win(state.wins.visidata)
		vim.cmd("terminal vd " .. vim.fn.shellescape(state.active_dataset))
		state.bufs.visidata = vim.api.nvim_get_current_buf()
	else
		vim.api.nvim_win_set_buf(state.wins.visidata, get_or_create_standby_buf())
	end

	-- 4. Setup R Console in Bottom-Right (Quadrant 3)
	ensure_r_console(state.wins.console, src)

	-- 5. Equalize windows:
	-- Left column (Source) preserves 100% full vertical height
	-- Right column splits exactly 50% height for VisiData, 50% height for R Console
	vim.cmd("wincmd =")

	-- 6. Restore focus to Source Editor
	state.is_zoomed = false
	vim.api.nvim_set_current_win(src)
	vim.notify("3-Quadrant layout activated (Source | VisiData / R Console)", vim.log.levels.INFO)
end

-- Close auxiliary quadrants and return to full-screen Source Editor
function M.close_layout()
	if console_poll_timer then
		pcall(function()
			console_poll_timer:stop()
			console_poll_timer:close()
		end)
		console_poll_timer = nil
	end

	if is_valid(state.wins.visidata) then
		vim.api.nvim_win_close(state.wins.visidata, false)
		state.wins.visidata = nil
	end
	if is_valid(state.wins.console) then
		vim.api.nvim_win_close(state.wins.console, false)
		state.wins.console = nil
	end
	state.is_zoomed = false
	local src = get_source_win()
	if is_valid(src) then
		vim.api.nvim_set_current_win(src)
	end
	vim.notify("3-Quadrant layout closed", vim.log.levels.INFO)
end

-- Master toggle for 3-quadrant layout
function M.toggle_layout()
	if M.is_layout_open() then
		M.close_layout()
	else
		M.open_layout()
	end
end

-- Launch VisiData in Quadrant 2
function M.open_visidata(filepath)
	if not M.is_layout_open() then
		M.open_layout()
	end

	if not is_valid(state.wins.visidata) then
		return
	end

	local src = get_source_win()
	vim.api.nvim_set_current_win(state.wins.visidata)

	local cmd = "vd"
	if filepath and filepath ~= "" and vim.fn.filereadable(filepath) == 1 then
		cmd = "vd " .. vim.fn.shellescape(filepath)
		state.active_dataset = filepath
	else
		cmd = "vd ."
	end

	vim.cmd("terminal " .. cmd)
	state.bufs.visidata = vim.api.nvim_get_current_buf()

	-- Keep focus in source editor so code editing is uninterrupted
	if is_valid(src) then
		vim.api.nvim_set_current_win(src)
	end
end

-- Quadrant 1: Focus Source Editor
function M.focus_source()
	if state.is_zoomed then
		vim.cmd("wincmd =")
		state.is_zoomed = false
	end
	local src = get_source_win()
	if is_valid(src) then
		vim.api.nvim_set_current_win(src)
		vim.cmd("stopinsert")
	end
end

-- Quadrant 2: Focus VisiData Viewer
function M.focus_visidata()
	if not M.is_layout_open() then
		M.open_layout()
	end
	if state.is_zoomed then
		vim.cmd("wincmd =")
		state.is_zoomed = false
	end
	if not is_valid(state.wins.visidata) then
		return
	end
	vim.api.nvim_set_current_win(state.wins.visidata)
	local cur_buf = vim.api.nvim_win_get_buf(state.wins.visidata)
	if vim.bo[cur_buf].buftype == "terminal" then
		vim.cmd("startinsert")
	else
		vim.cmd("stopinsert")
	end
end

-- Quadrant 3: Focus R Console
function M.focus_console()
	if not M.is_layout_open() then
		M.open_layout()
	end
	if state.is_zoomed then
		vim.cmd("wincmd =")
		state.is_zoomed = false
	end
	if not is_valid(state.wins.console) then
		return
	end

	local cur_buf = vim.api.nvim_win_get_buf(state.wins.console)
	local cbuf = get_console_buf()
	if not cbuf or cur_buf ~= cbuf then
		ensure_r_console(state.wins.console, state.wins.console)
	end

	if is_valid(state.wins.console) then
		vim.api.nvim_set_current_win(state.wins.console)
		local b = vim.api.nvim_win_get_buf(state.wins.console)
		if vim.bo[b].buftype == "terminal" then
			vim.cmd("startinsert")
		end
	end
end

-- Toggle Zoom on Source Editor (Full-screen script editing)
function M.toggle_zoom()
	if not M.is_layout_open() then
		return
	end
	local src = get_source_win()
	if not is_valid(src) then
		return
	end
	vim.api.nvim_set_current_win(src)
	if not state.is_zoomed then
		vim.cmd("wincmd _ | wincmd |")
		state.is_zoomed = true
		vim.notify("Source editor zoomed (press <leader>rz to restore)", vim.log.levels.INFO)
	else
		vim.cmd("wincmd =")
		state.is_zoomed = false
		vim.notify("3-Quadrant layout restored", vim.log.levels.INFO)
	end
end

-- Backwards-compatibility aliases
M.toggle_source = M.focus_source
M.toggle_visidata = M.focus_visidata
M.toggle_console = M.focus_console

-- Hook invoked when R successfully connects
function M.on_r_started()
	local cbuf = get_console_buf()
	if cbuf and is_valid(state.wins.console) then
		local cur = vim.api.nvim_get_current_win()
		local keep = (cur == state.wins.console or cur == state.wins.visidata) and cur or get_source_win()
		attach_console_to_win(state.wins.console, cbuf, keep)
	end

	if not state.is_zoomed then
		vim.cmd("wincmd =")
	end
end

-- TermClose autocmd: when VisiData exits with 'q', revert to clean standby buffer
vim.api.nvim_create_autocmd("TermClose", {
	group = vim.api.nvim_create_augroup("VisiDataQuadrantClose", { clear = true }),
	callback = function(args)
		if args.buf == state.bufs.visidata then
			state.active_dataset = nil
			vim.schedule(function()
				if is_valid(state.wins.visidata) then
					vim.api.nvim_win_set_buf(state.wins.visidata, get_or_create_standby_buf())
				end
			end)
		end
	end,
})

-- When an R file is opened in Quadrant 1 and layout is open, ensure R console connects
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("RStudioLayoutRFile", { clear = true }),
	pattern = { "r", "rmd", "quarto" },
	callback = function()
		if M.is_layout_open() then
			local cbuf = get_console_buf()
			if not cbuf or vim.api.nvim_win_get_buf(state.wins.console) ~= cbuf then
				ensure_r_console(state.wins.console)
			end
		end
	end,
})

-- Aliases and exports for compatibility
M.toggle_rstudio_layout = M.toggle_layout
M.get_console_buf = get_console_buf
M.attach_console_to_win = attach_console_to_win

_G.RLayout = M
_G.RStudioLayout = M

return {
	{
		"R-nvim/R.nvim",
		init = function()
			-- User Commands
			vim.api.nvim_create_user_command("RLayout", function()
				M.toggle_layout()
			end, { desc = "Toggle 3-quadrant layout (Source | VisiData / R Console)" })

			vim.api.nvim_create_user_command("RStudioLayout", function()
				M.toggle_layout()
			end, { desc = "Toggle 3-quadrant layout (Source | VisiData / R Console)" })

			-- Global navigation helper across Normal ('n'), Insert ('i'), Visual ('v'), and Terminal ('t') modes
			local map_nav = function(keys, action, desc)
				for _, k in ipairs(keys) do
					vim.keymap.set("n", k, action, { desc = desc, silent = true })
					vim.keymap.set("v", k, function()
						vim.cmd("normal! \27")
						action()
					end, { desc = desc, silent = true })
					vim.keymap.set("i", k, function()
						vim.cmd("stopinsert")
						action()
					end, { desc = desc, silent = true })
					vim.keymap.set("t", k, function()
						vim.cmd("stopinsert")
						action()
					end, { desc = desc, silent = true })
				end
			end

			-- Master Toggle (<A-0>, <M-0>, <leader>rs, <leader>rl)
			map_nav({ "<A-0>", "<M-0>" }, function() M.toggle_layout() end, "R: Toggle 3-quadrant layout")
			vim.keymap.set("n", "<leader>rs", function() M.toggle_layout() end, { desc = "R: Toggle 3-quadrant layout" })
			vim.keymap.set("n", "<leader>rl", function() M.toggle_layout() end, { desc = "R: Toggle 3-quadrant layout" })

			-- Quadrant Navigation:
			-- [1] Source Editor
			map_nav({ "<A-1>", "<M-1>" }, function() M.focus_source() end, "R [1]: Focus Source Editor")
			vim.keymap.set("n", "<leader>r1", function() M.focus_source() end, { desc = "R [1]: Focus Source Editor" })

			-- [2] VisiData Viewer
			map_nav({ "<A-2>", "<M-2>" }, function() M.focus_visidata() end, "R [2]: Focus VisiData Viewer")
			vim.keymap.set("n", "<leader>r2", function() M.focus_visidata() end, { desc = "R [2]: Focus VisiData Viewer" })

			-- [3] R Console
			map_nav({ "<A-3>", "<M-3>" }, function() M.focus_console() end, "R [3]: Focus R Console")
			vim.keymap.set("n", "<leader>r3", function() M.focus_console() end, { desc = "R [3]: Focus R Console" })

			-- [Z] Zoom Source Editor Full Screen
			vim.keymap.set("n", "<leader>rz", function() M.toggle_zoom() end, { desc = "R: Toggle Zoom Source Editor" })
		end,
	},
}
