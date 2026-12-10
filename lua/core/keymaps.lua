local opts = { noremap = true, silent = true }

-- Clear search highlights on pressing <Esc>
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { silent = true, desc = "Clear search highlights" })

-- Better navigation through wrapped lines
vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- File save & quit (replacing terminal-conflicting <C-s> and <C-q>)
vim.keymap.set("n", "<leader>w", "<cmd>w<CR>", { desc = "Save file" })
vim.keymap.set("n", "<leader>q", "<cmd>q<CR>", { desc = "Quit window" })

-- Centered scrolling and search jumps
vim.keymap.set("n", "<C-d>", "<C-d>zz", opts)
vim.keymap.set("n", "<C-u>", "<C-u>zz", opts)
vim.keymap.set("n", "n", "nzzzv", opts)
vim.keymap.set("n", "N", "Nzzzv", opts)

-- Window splits & navigation
vim.keymap.set("n", "<leader>sv", "<C-w>v", { desc = "Split vertically" })
vim.keymap.set("n", "<leader>sh", "<C-w>s", { desc = "Split horizontally" })
vim.keymap.set("n", "<leader>se", "<cmd>wincmd =<CR>", { desc = "Equalize split sizes" })
vim.keymap.set("n", "<leader>sx", "<cmd>close<CR>", { desc = "Close split" })

vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Window left" })
vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "Window down" })
vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "Window up" })
vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Window right" })

-- Resize windows with arrows
vim.keymap.set("n", "<Up>", "<cmd>resize -2<CR>", opts)
vim.keymap.set("n", "<Down>", "<cmd>resize +2<CR>", opts)
vim.keymap.set("n", "<Left>", "<cmd>vertical resize -2<CR>", opts)
vim.keymap.set("n", "<Right>", "<cmd>vertical resize +2<CR>", opts)

-- Buffer navigation (native [b / ]b in Neovim 0.11+ preserve <C-i> jump lists)
vim.keymap.set("n", "<leader>bn", "<cmd>enew<CR>", { desc = "New buffer" })

-- Delete single character without copying into register
vim.keymap.set("n", "x", '"_x', opts)

-- Keep last yanked item when pasting over visual selection (native Neovim v_P)
vim.keymap.set("x", "p", "P", opts)

-- Visual mode indentation without losing selection
vim.keymap.set("x", "<", "<gv", opts)
vim.keymap.set("x", ">", ">gv", opts)

-- Fast escape from insert mode
vim.keymap.set("i", "jk", "<ESC>", opts)
vim.keymap.set("i", "kj", "<ESC>", opts)

-- Delete previous word with Ctrl+Backspace in insert mode (<C-H> fallback for terminals)
vim.keymap.set("i", "<C-BS>", "<C-w>", { silent = true, desc = "Delete previous word" })
vim.keymap.set("i", "<C-H>", "<C-w>", { silent = true, desc = "Delete previous word" })

-- Yank to system clipboard
vim.keymap.set({ "n", "x" }, "<leader>y", [["+y]], { desc = "Yank to system clipboard" })
vim.keymap.set("n", "<leader>Y", [["+Y]], { desc = "Yank line to system clipboard" })

-- Native comment toggling (Neovim 0.10+ native commenting via <C-/> and <C-_>)
vim.keymap.set("n", "<C-/>", "gcc", { remap = true, desc = "Toggle line comment" })
vim.keymap.set("n", "<C-_>", "gcc", { remap = true, desc = "Toggle line comment" })
vim.keymap.set("x", "<C-/>", "gc", { remap = true, desc = "Toggle selection comment" })
vim.keymap.set("x", "<C-_>", "gc", { remap = true, desc = "Toggle selection comment" })

-- Diagnostic navigation & controls
vim.keymap.set("n", "[d", function()
	vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "Previous diagnostic" })
vim.keymap.set("n", "]d", function()
	vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "Next diagnostic" })
vim.keymap.set("n", "<leader>df", vim.diagnostic.open_float, { desc = "Floating diagnostic" })
vim.keymap.set("n", "<leader>dl", vim.diagnostic.setloclist, { desc = "Diagnostics list" })
vim.keymap.set("n", "<leader>do", function()
	vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, { desc = "Toggle diagnostics" })

-- Line wrapping toggle
vim.keymap.set("n", "<leader>lw", "<cmd>set wrap!<CR>", { desc = "Toggle line wrap" })

-- Linux native C/C++ and Python runner (replaces Windows .exe logic and <F5>)
local function get_binary_path()
	local base = vim.fn.expand("%:r")
	if not base:match("^/") and not base:match("^%./") then
		return "./" .. base
	end
	return base
end

vim.keymap.set("n", "<Leader>cf", function()
	vim.cmd.write()
	local bin = get_binary_path()
	vim.cmd("!g++ -g -Wall -Wextra -Werror -pedantic -std=c++20 % -o %:r && " .. bin)
end, { desc = "Compile and run C++" })

vim.keymap.set("n", "<Leader>cc", function()
	vim.cmd.write()
	local bin = get_binary_path()
	vim.cmd("!gcc -g -Wall -Wextra -Werror -pedantic -std=c11 % -o %:r && " .. bin)
end, { desc = "Compile and run C" })

vim.keymap.set("n", "<Leader>cr", function()
	vim.cmd("!" .. get_binary_path())
end, { desc = "Run compiled binary" })

vim.keymap.set("n", "<leader>cp", function()
	vim.cmd("w")
	local py = vim.fn.executable("python3") == 1 and "python3" or "python"
	vim.cmd("!" .. py .. " %")
end, { desc = "Run Python script" })

