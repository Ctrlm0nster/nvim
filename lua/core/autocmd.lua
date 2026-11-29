-- Highlight text when yanking
vim.api.nvim_create_autocmd("TextYankPost", {
	desc = "Highlight when yanking text",
	group = vim.api.nvim_create_augroup("HighlightYank", { clear = true }),
	callback = function()
		vim.hl.on_yank()
	end,
})

-- Always open help in vertical split
local help_group = vim.api.nvim_create_augroup("HelpVerticalSplit", { clear = true })
vim.api.nvim_create_autocmd("FileType", {
	group = help_group,
	pattern = "help",
	command = "wincmd L",
})

-- Prevent automatic comment insertion on newlines across all filetypes
local format_group = vim.api.nvim_create_augroup("FormatOptions", { clear = true })
vim.api.nvim_create_autocmd("FileType", {
	group = format_group,
	pattern = "*",
	callback = function()
		vim.opt_local.formatoptions:remove({ "c", "r", "o" })
	end,
})

