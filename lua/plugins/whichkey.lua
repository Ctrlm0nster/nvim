return {
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		dependencies = { "echasnovski/mini.icons" },
		opts = {
			spec = {
				{ "<leader>a", group = "Assembly (SplitAsm)" },
				{ "<leader>b", group = "Buffer" },
				{ "<leader>c", group = "Code / Compile" },
				{ "<leader>d", group = "Debug / Diagnostic" },
				{ "<leader>f", group = "Find / Format" },
				{ "<leader>r", group = "Refactor / RStudio" },
				{ "<leader>s", group = "Search / Split" },
				{ "<leader>t", group = "Terminal / Toggle" },
				{ "<leader>v", group = "VisiData" },
				{ "<leader>x", group = "Diagnostics / Quickfix" },
			},
		},
		keys = {
			{
				"<leader>?",
				function()
					require("which-key").show({ global = false })
				end,
				desc = "Buffer Local Keymaps (which-key)",
			},
		},
	},
	{
		"folke/todo-comments.nvim",
		event = "VimEnter",
		dependencies = { "nvim-lua/plenary.nvim" },
		opts = {
			signs = true,
			keywords = {
				VERBOSE = { icon = "󰛐 ", color = "info", alt = { "verbose", "Verbose" } },
			},
		},
		keys = {
			{
				"]t",
				function()
					require("todo-comments").jump_next()
				end,
				desc = "Next todo comment",
			},
			{
				"[t",
				function()
					require("todo-comments").jump_prev()
				end,
				desc = "Previous todo comment",
			},
		},
	},
}
