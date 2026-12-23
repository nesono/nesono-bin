-- From the repository root with Snacks installed: nvim --headless -u NONE -i NONE -l tests/move.lua
vim.opt.rtp:prepend(vim.env.SNACKS or vim.fn.stdpath("data") .. "/lazy/snacks.nvim")
vim.opt.rtp:prepend(vim.fn.getcwd() .. "/nvim")
local ok, snacks = pcall(require, "snacks")
assert(ok, "Move tests require folke/snacks.nvim. Run :Lazy install or set SNACKS to the plugin directory.")
snacks.setup({ picker = { enabled = true } })

local dir = vim.fn.tempname()
vim.fn.mkdir(dir .. "/.git", "p")
vim.fn.mkdir(dir .. "/src/sub", "p")
dir = vim.uv.fs_realpath(dir)
vim.env.OBSIDIAN_VAULT = dir .. "/missing"
local from = dir .. "/src/file.txt"
vim.fn.writefile({ "one", "two" }, from)
vim.cmd.edit(vim.fn.fnameescape(from))
local buf = vim.api.nvim_get_current_buf()
vim.cmd("normal! GAs")

local function open()
	local picker = require("config.move").open()
	assert(vim.wait(1000, function()
		return picker.input.win:valid() and picker:current() ~= nil
	end))
	return picker
end

local function confirm(picker, path)
	if path then
		picker.input:set(nil, path)
	end
	picker:action("confirm")
	vim.wait(100)
	assert(vim.api.nvim_get_current_buf() == buf)
end

local picker = open()
assert(picker.input:get() == "src/file.txt")
local function keys(input)
	vim.api.nvim_feedkeys(vim.keycode(input), "xt", false)
	vim.wait(50)
end
keys("i<Esc>")
assert(not picker.closed and vim.fn.mode() == "n")
keys("j")
assert(picker:current().text == "file.txt")
keys("k")
assert(picker:current().text == "sub/")
picker.input:set(nil, "src/sub/file.txt")
picker:find()
assert(vim.wait(1000, function()
	return picker:count() == 0
end))
keys("<Esc>")
vim.wait(100)
assert(vim.api.nvim_buf_get_name(buf) == from)
picker = open()
picker:action("complete_dir")
assert(picker.input:get() == "src/sub/file.txt")
vim.fn.confirm = function()
	return 1
end
confirm(picker)
assert(vim.fn.filereadable(from) == 0)
assert(not vim.bo.modified and vim.fn.line(".") == 2 and vim.fn.getline(2) == "twos")
vim.cmd.undo()
assert(vim.fn.getline(2) == "two")

vim.fn.writefile({ "keep" }, from)
confirm(open(), from)
assert(vim.fn.readfile(from)[1] == "keep")
assert(vim.api.nvim_buf_get_name(buf) == dir .. "/src/sub/file.txt")

vim.cmd.write()
vim.fn.confirm = function()
	return 2
end
confirm(open(), "new folder/note.txt")
assert(vim.fn.isdirectory(dir .. "/new folder") == 0)
vim.fn.confirm = function()
	return 1
end
confirm(open(), "new folder/note.txt")
assert(vim.api.nvim_buf_get_name(buf) == dir .. "/new folder/note.txt")
assert(vim.fn.readfile(dir .. "/new folder/note.txt")[2] == "two")
vim.cmd("normal! Goend")
vim.cmd.write()
assert(vim.fn.readfile(dir .. "/new folder/note.txt")[3] == "end")
vim.fn.delete(dir, "rf")
