-- Leader keys (must be set before plugins load)
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.have_nerd_font = true

-- Disable unused remote providers (removes checkhealth warnings)
vim.g.loaded_node_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0

-- Prevent vim.pack from auto-creating unused site/pack/core/opt directory
if vim.pack then
	local orig_pack_get = vim.pack.get
	vim.pack.get = function(...)
		local plug_dir = vim.fs.joinpath(vim.fn.stdpath("data"), "site", "pack", "core", "opt")
		if vim.fn.isdirectory(plug_dir) == 0 then
			return {}
		end
		return orig_pack_get(...)
	end
end

local opt = vim.opt

-- Line numbers & UI
opt.number = true
opt.relativenumber = true
opt.numberwidth = 4
opt.signcolumn = "yes"
opt.cursorline = true
opt.termguicolors = true
opt.background = "dark"
opt.showmode = false
opt.showtabline = 2
opt.cmdheight = 1
opt.conceallevel = 0
opt.winborder = "rounded"
opt.pumborder = "rounded"
opt.pumheight = 10
opt.pummaxwidth = 60

-- Clipboard & Mouse
opt.clipboard = "unnamedplus"
opt.mouse = "a"

-- Indentation & Tabs
opt.autoindent = true
opt.smartindent = true
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.softtabstop = 2
opt.breakindent = true

-- Search & Substitute
opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = true

-- Wrapping
opt.wrap = true
opt.linebreak = true
opt.whichwrap = "bs<>[]hl"

-- Splits
opt.splitbelow = true
opt.splitright = true

-- Scrolling & Margins
opt.scrolloff = 4
opt.sidescrolloff = 8

-- Backups, Swaps, & Undo
opt.swapfile = false
opt.backup = false
opt.writebackup = false
opt.undofile = true

-- Completion & Timing
opt.completeopt = "menuone,noselect"
opt.updatetime = 250
opt.timeoutlen = 300
opt.shortmess:append("c")
opt.iskeyword:append("-")
opt.formatoptions:remove({ "c", "r", "o" })
opt.fileencoding = "utf-8"
opt.backspace = "indent,eol,start"

-- Global diagnostic configuration
vim.diagnostic.config({
	virtual_text = true,
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = " ",
			[vim.diagnostic.severity.WARN] = " ",
			[vim.diagnostic.severity.INFO] = " ",
			[vim.diagnostic.severity.HINT] = "󰌵 ",
		},
	},
})
