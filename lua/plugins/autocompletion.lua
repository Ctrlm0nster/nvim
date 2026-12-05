return {
	"hrsh7th/nvim-cmp",
	event = "InsertEnter",
	dependencies = {
		{
			"L3MON4D3/LuaSnip",
			build = (vim.fn.executable("make") == 1) and "make install_jsregexp" or nil,
			dependencies = {
				{
					"rafamadriz/friendly-snippets",
					config = function()
						require("luasnip.loaders.from_vscode").lazy_load()
					end,
				},
			},
		},
		"saadparwaiz1/cmp_luasnip",
		"onsails/lspkind.nvim",
		"hrsh7th/cmp-nvim-lsp",
		"hrsh7th/cmp-path",
		"hrsh7th/cmp-buffer",
		"windwp/nvim-autopairs",
	},
	config = function()
		local cmp = require("cmp")
		local luasnip = require("luasnip")
		luasnip.setup({
			update_events = "TextChanged,TextChangedI",
			region_check_events = "CursorHold,InsertLeave",
			delete_check_events = "TextChanged,InsertLeave",
		})

		local kind_icons = {
			Text = "󰉿",
			Method = "m",
			Function = "󰊕",
			Constructor = "",
			Field = "",
			Variable = "󰆧",
			Class = "󰌗",
			Interface = "",
			Module = "",
			Property = "",
			Unit = "",
			Value = "󰎠",
			Enum = "",
			Keyword = "󰌋",
			Snippet = "",
			Color = "󰏘",
			File = "󰈙",
			Reference = "",
			Folder = "󰉋",
			EnumMember = "",
			Constant = "󰇽",
			Struct = "",
			Event = "",
			Operator = "󰆕",
			TypeParameter = "󰊄",
		}

		local selection = { behavior = cmp.SelectBehavior.Select }
		local format_item = require("lspkind").cmp_format({
			maxwidth = 50,
			ellipsis_char = "...",
			menu = {
				nvim_lsp = "[LSP] ",
				luasnip = "[Snippet]",
				buffer = "[Buffer]",
				path = "[Path]",
			},
			show_labelDetails = true,
			before = function(_, item)
				item.icon = kind_icons[item.kind] or item.icon
				return item
			end,
		})

		cmp.setup({
			snippet = {
				expand = function(args)
					luasnip.lsp_expand(args.body)
				end,
			},
			preselect = cmp.PreselectMode.None,
			completion = { completeopt = "menu,menuone,noinsert,noselect" },
			mapping = cmp.mapping.preset.insert({
				["<C-b>"] = cmp.mapping.scroll_docs(-4),
				["<C-f>"] = cmp.mapping.scroll_docs(4),
				["<CR>"] = cmp.mapping.confirm({ select = false }),
				["<Tab>"] = cmp.mapping(function(fallback)
					if luasnip.locally_jumpable(1) then
						cmp.abort()
						luasnip.jump(1)
					elseif cmp.visible() then
						cmp.select_next_item(selection)
					elseif luasnip.expandable() then
						luasnip.expand()
					else
						fallback()
					end
				end, { "i", "s" }),
				["<S-Tab>"] = cmp.mapping(function(fallback)
					if luasnip.locally_jumpable(-1) then
						cmp.abort()
						luasnip.jump(-1)
					elseif not cmp.select_prev_item(selection) then
						fallback()
					end
				end, { "i", "s" }),
				["<C-n>"] = cmp.mapping(function()
					if not cmp.select_next_item(selection) then
						cmp.complete()
					end
				end),
				["<C-p>"] = cmp.mapping(function()
					if not cmp.select_prev_item(selection) then
						cmp.complete()
					end
				end),
				["<C-Space>"] = cmp.mapping.complete(),
				["<C-l>"] = cmp.mapping(function(fallback)
					if luasnip.expand_or_locally_jumpable() then
						cmp.abort()
						luasnip.expand_or_jump()
					else
						fallback()
					end
				end, { "i", "s" }),
			}),
			sources = cmp.config.sources({
				{ name = "nvim_lsp" },
				{ name = "path" },
				{ name = "luasnip" },
			}, {
				{ name = "buffer", keyword_length = 3 },
			}),
			formatting = {
				fields = { "icon", "abbr", "menu" },
				format = format_item,
			},
		})

		cmp.event:on("confirm_done", require("nvim-autopairs.completion.cmp").on_confirm_done())

		-- Refresh the completion source when a server attaches during the current Insert session.
		vim.api.nvim_create_autocmd("LspAttach", {
			group = vim.api.nvim_create_augroup("CmpLspAttach", { clear = true }),
			callback = function(event)
				if event.buf == vim.api.nvim_get_current_buf() and vim.fn.exists("#cmp_nvim_lsp#InsertEnter") == 1 then
					vim.api.nvim_exec_autocmds("InsertEnter", {
						group = "cmp_nvim_lsp",
						buffer = event.buf,
						modeline = false,
					})
				end
			end,
		})
	end,
}
