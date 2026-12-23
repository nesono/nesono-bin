local vault = vim.env.OBSIDIAN_VAULT
vault = vim.fs.normalize(vault and vault ~= "" and vault or "~/Documents/obsidian/")

local function fold_frontmatter(event)
	if vim.bo[event.buf].filetype ~= "markdown" or vim.wo.foldmethod ~= "manual" or not vim.wo.foldenable then
		return
	end
	if not vim.fn.getline(1):match("^%-%-%-%s*$") or vim.fn.foldlevel(1) > 0 then
		return
	end

	local root = vim.uv.fs_realpath(vault)
	local path = vim.uv.fs_realpath(event.file)
	if not root or not path or not vim.fs.relpath(root, path) then
		return
	end

	for line = 2, vim.api.nvim_buf_line_count(event.buf) do
		if vim.fn.foldlevel(line) > 0 then
			return
		end
		local text = vim.fn.getline(line)
		if text:match("^%-%-%-%s*$") or text:match("^%.%.%.%s*$") then
			if vim.wo.foldtext == "foldtext()" then
				vim.wo.foldtext = [[v:foldstart == 1 ? printf('▶ Metadata (%d lines)', v:foldend) : foldtext()]]
			end
			vim.cmd("1," .. line .. "fold")
			return
		end
	end
end

return {
	"obsidian-nvim/obsidian.nvim",
	cond = vim.fn.isdirectory(vault) == 1,
	cmd = "Obsidian",
	init = function()
		vim.api.nvim_create_autocmd("BufWinEnter", {
			desc = "Fold YAML front matter in Obsidian notes",
			callback = fold_frontmatter,
		})

		local map = require("config.usage").map
		map("n", "<leader>ov", function()
			require("oil").open(vault)
		end, { desc = "Open Obsidian vault" })
		map("n", "<leader>oq", "<cmd>Obsidian quick_switch<cr>", { desc = "Quick switch Obsidian notes" })
		map("n", "<leader>os", "<cmd>Obsidian search<cr>", { desc = "Search Obsidian notes" })
		map("n", "<leader>on", "<cmd>Obsidian new<cr>", { desc = "New Obsidian note" })
		map("x", "<leader>ol", "<cmd>Obsidian link<cr>", { desc = "Link selection to Obsidian note" })
		map("x", "<leader>oL", "<cmd>Obsidian link_new<cr>", { desc = "Link selection to new Obsidian note" })
	end,
	version = "*", -- recommended, use latest release instead of latest commit
	lazy = true,
	ft = "markdown",
	-- Replace the above line with this if you only want to load obsidian.nvim for markdown files in your vault:
	-- event = {
	--   -- If you want to use the home shortcut '~' here you need to call 'vim.fn.expand'.
	--   -- E.g. "BufReadPre " .. vim.fn.expand "~" .. "/my-vault/*.md"
	--   -- refer to `:h file-pattern` for more examples
	--   "BufReadPre path/to/my-vault/*.md",
	--   "BufNewFile path/to/my-vault/*.md",
	-- },
	dependencies = {
		"folke/snacks.nvim",
	},
	opts = {
		legacy_commands = false,
		picker = {
			name = "snacks.picker",
		},
		workspaces = {
			{
				name = "sync",
				path = vault,
			},
		},
	},
}
