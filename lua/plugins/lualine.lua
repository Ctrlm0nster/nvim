return {
	"nvim-lualine/lualine.nvim",
	dependencies = { "nvim-tree/nvim-web-devicons" },
	config = function()
		local colors = {
			bg = "#0B0D12",
			panel = "#11131A",
			fg = "#D8DEE9",
			muted = "#7A8798",
			blue = "#5C7CFA",
			cyan = "#56B6C2",
			gold = "#E5C07B",
			red = "#E06C75",
			green = "#98C379",
			purple = "#8C7AE6",
		}

		local dark_knight_theme = {
			normal = {
				a = { fg = colors.bg, bg = colors.blue, gui = "bold" },
				b = { fg = colors.fg, bg = colors.panel },
				c = { fg = colors.muted, bg = colors.bg },
			},
			insert = {
				a = { fg = colors.bg, bg = colors.cyan, gui = "bold" },
				b = { fg = colors.fg, bg = colors.panel },
			},
			visual = {
				a = { fg = colors.bg, bg = colors.purple, gui = "bold" },
				b = { fg = colors.fg, bg = colors.panel },
			},
			replace = {
				a = { fg = colors.bg, bg = colors.red, gui = "bold" },
				b = { fg = colors.fg, bg = colors.panel },
			},
			command = {
				a = { fg = colors.bg, bg = colors.gold, gui = "bold" },
				b = { fg = colors.fg, bg = colors.panel },
			},
			inactive = {
				a = { fg = colors.muted, bg = colors.bg },
				b = { fg = colors.muted, bg = colors.bg },
				c = { fg = colors.muted, bg = colors.bg },
			},
		}

		local function wide_enough()
			return vim.fn.winwidth(0) > 90
		end

		local function extra_wide()
			return vim.fn.winwidth(0) > 120
		end

		local mode = {
			"mode",
			fmt = function(str)
				return " " .. str
			end,
		}

		local branch = {
			"branch",
			icon = "",
		}

		local buffers = {
			"buffers",
			show_filename_only = true,
			hide_filename_extension = false,
			show_modified_status = true,
			mode = 2,
			max_length = function()
				return math.floor(vim.o.columns * 2 / 3)
			end,
			filetype_names = {
				TelescopePrompt = "Telescope",
				alpha = "Alpha",
				["neo-tree"] = "NeoTree",
			},
			symbols = {
				modified = " ●",
				alternate_file = "",
				directory = "",
			},
		}

		local diagnostics = {
			"diagnostics",
			sources = { "nvim_diagnostic" },
			sections = { "error", "warn", "info", "hint" },
			symbols = { error = " ", warn = " ", info = " ", hint = "󰌵 " },
			colored = true,
			update_in_insert = false,
			always_visible = false,
		}

		local diff = {
			"diff",
			colored = true,
			symbols = { added = " ", modified = " ", removed = " " },
			cond = wide_enough,
		}

		local function current_time()
			return os.date("%H:%M")
		end

		local function current_directory()
			local cwd = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
			return "󰉋 " .. cwd
		end

		local function recording_register()
			local reg = vim.fn.reg_recording()
			if reg == "" then
				return ""
			end
			return "󰻃 REC @" .. reg
		end

		local function search_results()
			if vim.v.hlsearch == 0 then
				return ""
			end

			local ok, result = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 200 })
			if not ok or not result or result.total == 0 then
				return ""
			end

			return string.format("󰱼 %d/%d", result.current, result.total)
		end

		local function visual_selection()
			local mode_now = vim.fn.mode()
			if not mode_now:match("[vV\22]") then
				return ""
			end

			local start_line = vim.fn.line("v")
			local end_line = vim.fn.line(".")
			local lines = math.abs(end_line - start_line) + 1
			return "󰈈 " .. lines .. "L"
		end

		local function lsp_status()
			local clients = vim.lsp.get_clients({ bufnr = 0 })
			if #clients == 0 then
				return " No LSP"
			end

			local names = {}
			for _, client in ipairs(clients) do
				table.insert(names, client.name)
			end

			return " " .. table.concat(names, ", ")
		end

		local function format_status()
			local clients = vim.lsp.get_clients({ bufnr = 0 })
			for _, client in ipairs(clients) do
				if client:supports_method("textDocument/formatting") then
					return "󰉢 fmt"
				end
			end
			return ""
		end

		local filetype = {
			"filetype",
			icon_only = false,
			colored = true,
		}

		local fileformat = {
			"fileformat",
			symbols = {
				unix = "LF",
				dos = "CRLF",
				mac = "CR",
			},
			cond = extra_wide,
		}

		local filesize = {
			"filesize",
			cond = wide_enough,
		}

		require("lualine").setup({
			options = {
				icons_enabled = true,
				theme = "auto",
				section_separators = { left = "", right = "" },
				component_separators = { left = "", right = "" },
				disabled_filetypes = { "snacks_dashboard" },
				always_divide_middle = true,
				globalstatus = true,
			},
			sections = {
				lualine_a = { mode },
				lualine_b = { current_directory, branch, diff },
				lualine_c = { buffers, diagnostics, recording_register, visual_selection, search_results },
				lualine_x = {
					lsp_status,
					format_status,
					"encoding",
					fileformat,
					filetype,
				},
				lualine_y = { { "progress" }, { "location" } },
				lualine_z = {
					{
						current_time,
						icon = "󰥔",
					},
				},
			},
			inactive_sections = {
				lualine_a = {},
				lualine_b = {},
				lualine_c = { { "filename", path = 1 } },
				lualine_x = { filetype, { "location" } },
				lualine_y = {},
				lualine_z = {},
			},
			tabline = {},
			extensions = { "fzf", "mason", "lazy" },
		})
	end,
}
