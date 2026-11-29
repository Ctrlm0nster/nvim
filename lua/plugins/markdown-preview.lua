return {
	"iamcco/markdown-preview.nvim",
	cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
	ft = { "markdown" },
	build = "cd app && npm install",
	keys = {
		{
			"<leader>mp",
			"<cmd>MarkdownPreviewToggle<cr>",
			ft = "markdown",
			desc = "Markdown Preview Toggle",
		},
	},
	init = function()
		vim.g.mkdp_filetypes = { "markdown" }
		vim.g.mkdp_combine_preview = 1
	end,
}
