return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			-- Install necessary parsers
			local parsers = {
				"lua",
				"python",
				"typescript",
				"vim",
				"vimdoc",
				"regex",
				"gitignore",
				"yaml",
				"make",
				"markdown",
				"markdown_inline",
				"r",
				"csv",
				"latex",
				"rnoweb",
				"typst",
				"cpp",
				"c",
				"bash",
				"cmake",
			}

			-- Call install for the parsers (runs async)
			require("nvim-treesitter").install(parsers)

			-- Enable syntax highlighting globally for supported languages
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("treesitter-highlight", { clear = true }),
				callback = function(args)
					local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
					-- Only start if a parser exists for this language
					if lang then
						pcall(vim.treesitter.start, args.buf, lang)
					end
				end,
			})

			-- Enable indent globally (matches old indent = { enable = true })
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("treesitter-indent", { clear = true }),
				callback = function()
					vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end,
			})
		end,
	},
}
