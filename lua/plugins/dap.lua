return {
	{
		"mfussenegger/nvim-dap",
		event = "VeryLazy",
		dependencies = {
			"rcarriga/nvim-dap-ui",
			"nvim-neotest/nvim-nio",
			"jay-babu/mason-nvim-dap.nvim",
			"theHamsta/nvim-dap-virtual-text",
		},
		config = function()
			local dap = require("dap")
			local dapui = require("dapui")

			-- Mason DAP integration
			require("mason-nvim-dap").setup({
				ensure_installed = { "codelldb" },
				automatic_installation = true,
				handlers = {},
			})

			-- Virtual text setup
			require("nvim-dap-virtual-text").setup({
				commented = true,
				highlight_changed_variables = true,
				show_stop_reason = true,
			})

			-- DAP UI setup
			dapui.setup({
				icons = { expanded = "▾", collapsed = "▸", current_frame = "▸" },
				mappings = {
					expand = { "<CR>", "<2-LeftMouse>" },
					open = "o",
					remove = "d",
					edit = "e",
					repl = "r",
					toggle = "t",
				},
				layouts = {
					{
						elements = {
							{ id = "scopes", size = 0.35 },
							{ id = "breakpoints", size = 0.20 },
							{ id = "stacks", size = 0.25 },
							{ id = "watches", size = 0.20 },
						},
						size = 40,
						position = "left",
					},
					{
						elements = {
							{ id = "repl", size = 0.60 },
							{ id = "console", size = 0.40 },
						},
						size = 10,
						position = "bottom",
					},
				},
			})

			-- Automatically open/close DAP UI during debugging sessions
			dap.listeners.after.event_initialized["dapui_config"] = function()
				dapui.open()
			end
			dap.listeners.before.event_terminated["dapui_config"] = function()
				dapui.close()
			end
			dap.listeners.before.event_exited["dapui_config"] = function()
				dapui.close()
			end

			-- Custom Signs
			local signs = {
				DapBreakpoint = { text = "●", texthl = "DiagnosticError" },
				DapBreakpointCondition = { text = "◆", texthl = "DiagnosticWarn" },
				DapBreakpointRejected = { text = "", texthl = "DiagnosticInfo" },
				DapLogPoint = { text = "", texthl = "DiagnosticInfo" },
				DapStopped = { text = "▶", texthl = "DiagnosticOk", linehl = "CursorLine" },
			}
			for type, icon in pairs(signs) do
				vim.fn.sign_define(type, icon)
			end

			-- Enable assembly filetype & attach asm-lsp to DAP disassembly buffers
			vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter" }, {
				pattern = "dap-src://*",
				callback = function(args)
					if vim.bo[args.buf].filetype ~= "asm" then
						vim.bo[args.buf].filetype = "asm"
					end
					local asm_cmd = vim.fn.exepath("asm-lsp")
					if asm_cmd == "" then
						asm_cmd = vim.fn.stdpath("data") .. "/mason/bin/asm-lsp"
					end
					if vim.fn.executable(asm_cmd) == 1 then
						vim.lsp.start({
							name = "asm_lsp",
							cmd = { asm_cmd },
							root_dir = vim.uv.cwd(),
						}, { bufnr = args.buf })
					end
				end,
			})

			-- CodeLLDB Adapter configuration
			local codelldb_path = vim.fn.exepath("codelldb")
			if codelldb_path == "" then
				codelldb_path = vim.fn.stdpath("data") .. "/mason/bin/codelldb"
			end

			dap.adapters.codelldb = {
				type = "server",
				port = "${port}",
				executable = {
					command = codelldb_path,
					args = { "--port", "${port}" },
				},
			}

			-- C / C++ Configurations
			dap.configurations.cpp = {
				{
					name = "Launch executable (auto-detect / prompt)",
					type = "codelldb",
					request = "launch",
					program = function()
						local default_binary = vim.fn.expand("%:p:r")
						if vim.fn.filereadable(default_binary) == 1 then
							return vim.fn.input("Path to executable: ", default_binary, "file")
						end
						return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
					end,
					cwd = "${workspaceFolder}",
					stopOnEntry = false,
					args = {},
				},
				{
					name = "Launch executable with arguments",
					type = "codelldb",
					request = "launch",
					program = function()
						local default_binary = vim.fn.expand("%:p:r")
						if vim.fn.filereadable(default_binary) == 1 then
							return vim.fn.input("Path to executable: ", default_binary, "file")
						end
						return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
					end,
					args = function()
						local args_str = vim.fn.input("Arguments: ")
						return vim.split(args_str, " +", { trimempty = true })
					end,
					cwd = "${workspaceFolder}",
					stopOnEntry = false,
				},
				{
					name = "Attach to process",
					type = "codelldb",
					request = "attach",
					pid = require("dap.utils").pick_process,
					args = {},
				},
			}

			-- Share C++ configuration with C
			dap.configurations.c = dap.configurations.cpp

			-- Keybindings
			local map = function(mode, lhs, rhs, desc)
				vim.keymap.set(mode, lhs, rhs, { desc = "Debug: " .. desc })
			end

			-- Standard IDE Function keys
			map("n", "<F5>", dap.continue, "Start/Continue")
			map("n", "<F9>", dap.toggle_breakpoint, "Toggle Breakpoint")
			map("n", "<F10>", dap.step_over, "Step Over")
			map("n", "<F11>", dap.step_into, "Step Into")
			map("n", "<F12>", dap.step_out, "Step Out")

			-- Mnemonic Leader keys (avoids conflict with <leader>df, <leader>dl, <leader>do, <leader>ds)
			map("n", "<leader>db", dap.toggle_breakpoint, "Toggle Breakpoint")
			map("n", "<leader>dB", function()
				dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
			end, "Conditional Breakpoint")
			map("n", "<leader>dc", dap.continue, "Start/Continue")
			map("n", "<leader>di", dap.step_into, "Step Into")
			map("n", "<leader>dn", dap.step_over, "Step Over (Next)")
			map("n", "<leader>dO", dap.step_out, "Step Out")
			map("n", "<leader>dq", dap.terminate, "Terminate")
			map("n", "<leader>dr", dap.repl.toggle, "Toggle REPL")
			map("n", "<leader>du", dapui.toggle, "Toggle DAP UI")
			map("n", "<leader>dC", dap.clear_breakpoints, "Clear All Breakpoints")
			map({ "n", "x" }, "<leader>de", function()
				dapui.eval(nil, { enter = true })
			end, "Evaluate Expression (focus float)")
			map("n", "<leader>dE", function()
				local expr = vim.fn.input("Eval expression: ")
				if expr ~= "" then
					dapui.eval(expr, { enter = true })
				end
			end, "Evaluate Input Expression")
		end,
	},
}
