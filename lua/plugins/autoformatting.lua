return {
	"stevearc/conform.nvim",
	event = { "BufWritePre" },
	cmd = { "ConformInfo" },
	keys = {
		{
			"<leader>fm",
			function()
				require("conform").format({ async = true, lsp_format = "fallback" })
			end,
			mode = { "n", "x" },
			desc = "Format buffer",
		},
	},
	opts = {
		formatters_by_ft = {
			lua = { "stylua" },
			python = { "ruff_format", "ruff_organize_imports" },
			javascript = { "prettier" },
			typescript = { "prettier" },
			html = { "prettier" },
			json = { "prettier" },
			yaml = { "prettier" },
			markdown = { "prettier" },
			c = { "clang-format" },
			cpp = { "clang-format" },
			sh = { "shfmt" },
			bash = { "shfmt" },
		},
		formatters = {
			["clang-format"] = {
				prepend_args = function(self, ctx)
					local path = ctx.dirname or vim.fn.getcwd()
					local has_clang_format = vim.fs.find({ ".clang-format", "_clang-format" }, {
						upward = true,
						path = path,
					})[1]
					if not has_clang_format then
						return { "-style={BasedOnStyle: LLVM, ColumnLimit: 120}" }
					end
					return {}
				end,
			},
		},
		format_on_save = {
			timeout_ms = 500,
			lsp_format = "fallback",
		},
	},
}
