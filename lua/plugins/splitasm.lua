local function find_project_root(bufnr)
	local buf_path = vim.api.nvim_buf_get_name(bufnr or 0)
	local start_dir = (buf_path ~= "" and vim.fs.dirname(buf_path)) or vim.uv.cwd() or "."
	local root = vim.fs.root(start_dir, {
		"build/build.ninja",
		"build.ninja",
		"CMakeLists.txt",
		"makefile",
		"Makefile",
		"GNUmakefile",
		".git",
	})
	return root or vim.uv.cwd() or "."
end

local function auto_detect_build_cmd(bufnr)
	local root = find_project_root(bufnr)
	local cwd = vim.uv.cwd()
	local is_cwd = (root == cwd)

	local function exists(rel)
		local p = vim.fs.joinpath(root, rel)
		return (vim.uv.fs_stat(p) ~= nil), p
	end

	if exists("build/build.ninja") then
		return is_cwd and "ninja -C build" or ("ninja -C " .. vim.fs.joinpath(root, "build"))
	elseif exists("build.ninja") then
		return is_cwd and "ninja" or ("ninja -C " .. root)
	elseif exists("build/makefile") or exists("build/Makefile") or exists("build/GNUmakefile") then
		return is_cwd and "make -C build" or ("make -C " .. vim.fs.joinpath(root, "build"))
	elseif exists("makefile") or exists("Makefile") or exists("GNUmakefile") then
		return is_cwd and "make" or ("make -C " .. root)
	end
	return nil
end

return {
	"NickTsaizer/splitasm.nvim",
	cmd = {
		"SplitAsm",
		"SplitAsmOpen",
		"SplitAsmSetup",
		"SplitAsmConfig",
		"SplitAsmToggleSync",
		"SplitAsmToggleLineNumbers",
		"SplitAsmToggleHideAddress",
	},
	keys = {
		{
			"<leader>ao",
			function()
				require("splitasm").open()
			end,
			desc = "Open disassembly split",
		},
		{ "<leader>as", "<cmd>SplitAsmSetup<CR>", desc = "Guided setup (build cmd & binary)" },
		{ "<leader>ac", "<cmd>SplitAsmConfig<CR>", desc = "Configure settings" },
		{ "<leader>at", "<cmd>SplitAsmToggleSync<CR>", desc = "Toggle cursor sync" },
		{ "<leader>al", "<cmd>SplitAsmToggleLineNumbers<CR>", desc = "Toggle line numbers" },
		{ "<leader>aa", "<cmd>SplitAsmToggleHideAddress<CR>", desc = "Toggle hide address" },
	},
	opts = {
		auto_sync = true,
		show_line_numbers = true,
		hide_address = false,
		strip_operand_sizes = false,
		source_row_colors = true,
		preferred_objdump = "gnu-objdump",
	},
	config = function(_, opts)
		local splitasm = require("splitasm")
		splitasm.setup(opts)

		local user_configured = false
		local orig_setup_wizard = splitasm.setup_wizard
		local orig_configure = splitasm.configure

		splitasm.setup_wizard = function(...)
			user_configured = true
			return orig_setup_wizard(...)
		end

		splitasm.configure = function(...)
			user_configured = true
			return orig_configure(...)
		end

		local orig_open = splitasm.open
		splitasm.open = function(exec_path_override)
			local cfg = require("splitasm.config")
			if not user_configured then
				local detected = auto_detect_build_cmd(0)
				if detected then
					cfg.update({ compiler_cmd = detected })
				end
			end
			return orig_open(exec_path_override)
		end
	end,
}
