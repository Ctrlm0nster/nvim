local function setup_terminal_highlights()
	local bg = "#121318"
	local p_file = io.open(vim.fn.expand("~/.cache/ryoku/colors.json"), "r")
	if p_file then
		local data = p_file:read("*a")
		p_file:close()
		local ok, parsed = pcall(vim.json.decode, data)
		if ok and parsed and parsed.background then
			bg = parsed.background
		end
	end
	vim.api.nvim_set_hl(0, "SnacksTerminalNormal", { bg = bg, fg = "#e3e1e9" })
	vim.api.nvim_set_hl(0, "SnacksTerminalBorder", { fg = "#00f5ff", bold = true })
	vim.api.nvim_set_hl(0, "SnacksTerminalTitle", { fg = "#00f5ff", bold = true })
end

setup_terminal_highlights()
vim.api.nvim_create_autocmd("ColorScheme", {
	group = vim.api.nvim_create_augroup("SnacksTerminalHighlights", { clear = true }),
	callback = setup_terminal_highlights,
})

return {
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		opts = {
			bigfile = { enabled = true },
			explorer = { enabled = true },
			image = { enabled = true },
			indent = { enabled = true },
			input = { enabled = true },
			notifier = { enabled = true },
			quickfile = { enabled = true },
			scroll = { enabled = true },
			statuscolumn = { enabled = true },
			words = { enabled = true },
			picker = {
				enabled = true,
				ui_select = true,
				sources = {
					explorer = {
						hidden = true,
						ignored = true,
					},
				},
			},
			dashboard = {
				enabled = true,
				preset = {
					header = [[

          ██████╗ ██╗   ██╗ ██████╗ ██╗  ██╗██╗   ██╗
          ██╔══██╗╚██╗ ██╔╝██╔═══██╗██║ ██╔╝██║   ██║
          ██████╔╝ ╚████╔╝ ██║   ██║█████╔╝ ██║   ██║
          ██╔══██╗  ╚██╔╝  ██║   ██║██╔═██╗ ██║   ██║
          ██║  ██║   ██║   ╚██████╔╝██║  ██╗╚██████╔╝
          ╚═╝  ╚═╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝ ╚═════╝

          ]],
					keys = {
						{
							icon = " ",
							key = "f",
							desc = "Find File",
							action = ":lua Snacks.dashboard.pick('files')",
						},
						{ icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
						{
							icon = " ",
							key = "g",
							desc = "Find Text",
							action = ":lua Snacks.dashboard.pick('live_grep')",
						},
						{
							icon = " ",
							key = "r",
							desc = "Recent Files",
							action = ":lua Snacks.dashboard.pick('oldfiles')",
						},
						{
							icon = " ",
							key = "c",
							desc = "Config",
							action = ":lua Snacks.dashboard.pick('files', { cwd = vim.fn.stdpath('config') })",
						},
						{ icon = " ", key = "s", desc = "Restore Session", section = "session" },
						{ icon = "󰦨 ", key = "h", desc = "Checkhealth", action = ":checkhealth" },
						{ icon = "󰒲 ", key = "l", desc = "Lazy", action = ":Lazy" },
						{ icon = " ", key = "q", desc = "Quit", action = ":qa" },
					},
				},
			},
		},
		keys = {
			-- Explorer (replaces neo-tree)
			{ "<leader>e", function() Snacks.explorer() end, desc = "Toggle Explorer" },
			{ "\\", function() Snacks.explorer.reveal() end, desc = "Reveal file in Explorer" },

			{
				"<leader>tf",
				function()
					Snacks.terminal(nil, {
						win = {
							position = "float",
							border = { "┏", "━", "┓", "┃", "┛", "━", "┗", "┃" },
							width = 0.85,
							height = 0.85,
							backdrop = 60,
							wo = {
								winhighlight = "Normal:SnacksTerminalNormal,NormalNC:SnacksTerminalNormal,FloatBorder:SnacksTerminalBorder,FloatTitle:SnacksTerminalTitle",
							},
						},
					})
				end,
				desc = "Floating Terminal",
			},
			{ "<leader>tv", function() Snacks.terminal(nil, { win = { position = "right" } }) end, desc = "Vertical Terminal" },
			{ "<leader>ts", function() Snacks.terminal(nil, { win = { position = "bottom" } }) end, desc = "Horizontal Terminal" },
			{ "<leader>tg", function() Snacks.lazygit() end, desc = "Toggle LazyGit" },

			-- Undo History (replaces undotree)
			{ "<leader>u", function() Snacks.picker.undo() end, desc = "Undo History" },

			-- Buffer Management
			{ "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete Buffer" },

			-- Pickers
			{ "<leader><space>", function() Snacks.picker.buffers() end, desc = "Buffers" },
			{ "<leader>/", function() Snacks.picker.grep_buffers() end, desc = "Grep Open Buffers" },
			{ "<leader>ff", function() Snacks.picker.files() end, desc = "Find Files" },
			{ "<leader>fh", function() Snacks.picker.help() end, desc = "Help Pages" },
			{ "<leader>sg", function() Snacks.picker.grep() end, desc = "Grep" },
			{
				"<leader>sw",
				function()
					Snacks.picker.grep_word()
				end,
				mode = { "n", "x" },
				desc = "Visual selection or word",
			},
			{ "<leader>sd", function() Snacks.picker.diagnostics() end, desc = "Diagnostics" },
			{ "<leader>s.", function() Snacks.picker.recent() end, desc = "Recent" },
			{ "<leader>sk", function() Snacks.picker.keymaps() end, desc = "Keymaps" },
			{ "<leader>sr", function() Snacks.picker.resume() end, desc = "Resume" },
			{ "<leader>ss", function() Snacks.picker.lsp_symbols() end, desc = "LSP Symbols" },
			{ "<leader>ds", function() Snacks.picker.lsp_symbols() end, desc = "Document Symbols" },
			{ "<leader>st", function() Snacks.picker.todo_comments() end, desc = "Todo / Tags (including VERBOSE)" },

			-- Diagnostics & Quickfix (replaces trouble.nvim)
			{ "<leader>xx", function() Snacks.picker.diagnostics() end, desc = "Workspace Diagnostics" },
			{ "<leader>xX", function() Snacks.picker.diagnostics_buffer() end, desc = "Buffer Diagnostics" },
			{ "<leader>xL", function() Snacks.picker.loclist() end, desc = "Location List" },
			{ "<leader>xQ", function() Snacks.picker.qflist() end, desc = "Quickfix List" },
		},
	},
}
