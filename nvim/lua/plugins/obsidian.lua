local vault = vim.env.OBSIDIAN_VAULT
vault = vim.fs.normalize(vault and vault ~= "" and vault or "~/Documents/obsidian/")

return {
	"obsidian-nvim/obsidian.nvim",
	cond = vim.fn.isdirectory(vault) == 1,
	cmd = "Obsidian",
	init = function()
		local map = require("config.usage").map
		map("n", "<leader>ov", function()
			require("oil").open(vault)
		end, { desc = "Open Obsidian vault" })
		map("n", "<leader>oq", "<cmd>Obsidian quick_switch<cr>", { desc = "Quick switch Obsidian notes" })
		map("n", "<leader>os", "<cmd>Obsidian search<cr>", { desc = "Search Obsidian notes" })
		map("n", "<leader>on", "<cmd>Obsidian new<cr>", { desc = "New Obsidian note" })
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
