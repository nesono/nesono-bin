local M = {}
local api, fs, uv = vim.api, vim.fs, vim.uv

local function root_for(file)
	local vault = vim.env.OBSIDIAN_VAULT
	vault = fs.normalize(vault and vault ~= "" and vault or "~/Documents/obsidian")
	vault = uv.fs_realpath(vault) or vault
	if fs.relpath(vault, file) then
		return vault
	end
	local cwd = vim.fn.getcwd()
	return fs.root(file, ".git") or (fs.relpath(cwd, file) and cwd) or fs.dirname(file)
end

local function resolve(root, path)
	if not vim.startswith(path, "/") and not vim.startswith(path, "~/") then
		path = fs.joinpath(root, path)
	end
	return fs.normalize(path, { expand_env = false })
end

local function warn(message)
	vim.notify(message, vim.log.levels.WARN, { title = "Move file" })
end

local function unchanged(path, source)
	local current = uv.fs_lstat(path)
	return current
		and current.ino == source.ino
		and current.dev == source.dev
		and vim.deep_equal(current.mtime, source.mtime)
end

local function move(buf, from, to, source)
	if not api.nvim_buf_is_valid(buf) or api.nvim_buf_get_name(buf) ~= from then
		return warn("Source buffer changed")
	end
	if from == to then
		return
	end
	if not unchanged(from, source) then
		return warn("Source file is missing or changed")
	end
	if uv.fs_lstat(to) or vim.fn.bufloaded(to) == 1 then
		return warn("Destination already exists: " .. to)
	end
	if vim.bo[buf].modified and vim.fn.confirm("Save changes and move this file?", "&Yes\n&No", 2) ~= 1 then
		return
	end
	local parent = fs.dirname(to)
	if not uv.fs_stat(parent) then
		if vim.fn.confirm("Create " .. parent .. "?", "&Yes\n&No", 2) ~= 1 then
			return
		end
		local ok, err = pcall(vim.fn.mkdir, parent, "p")
		if not ok then
			return warn(err)
		end
	end

	local params = { files = { { oldUri = vim.uri_from_fname(from), newUri = vim.uri_from_fname(to) } } }
	local clients = vim.lsp.get_clients({ bufnr = buf })
	local edits = {}
	for _, client in ipairs(clients) do
		if client:supports_method("workspace/willRenameFiles") then
			local reply = client:request_sync("workspace/willRenameFiles", params, 2000, buf)
			if not reply or reply.err then
				return warn(client.name .. " could not prepare the rename")
			end
			if reply.result and reply.result ~= vim.NIL then
				table.insert(edits, { edit = reply.result, encoding = client.offset_encoding })
			end
		end
	end

	-- :saveas keeps undo history and lets subsequent :write commands work.
	-- Never force it: a destination created while waiting for the LSP must win.
	local saved, reason = pcall(api.nvim_buf_call, buf, function()
		for _, change in ipairs(edits) do
			vim.lsp.util.apply_workspace_edit(change.edit, change.encoding)
		end
		if uv.fs_lstat(to) then
			error("Destination already exists: " .. to)
		end
		vim.cmd("keepalt saveas " .. vim.fn.fnameescape(to))
	end)
	if not saved then
		return warn(reason)
	end
	if not unchanged(from, source) or not uv.fs_stat(to) or api.nvim_buf_get_name(buf) ~= to then
		return warn("File changed during move. Check both paths before removing the original.")
	end
	local ok, err = uv.fs_chmod(to, source.mode % 512)
	if not ok then
		return warn(err)
	end
	local removed, failure = uv.fs_unlink(from)
	if not removed then
		return warn(failure)
	end
	for _, client in ipairs(clients) do
		if client:supports_method("workspace/didRenameFiles") then
			client:notify("workspace/didRenameFiles", params)
		end
	end
end

function M.open()
	local ok, snacks = pcall(require, "snacks")
	if not ok then
		return warn("Move File requires folke/snacks.nvim. Check your plugin configuration and run :Lazy install.")
	end
	local buf = api.nvim_get_current_buf()
	local from = api.nvim_buf_get_name(buf)
	local source = uv.fs_lstat(from)
	if vim.bo[buf].buftype ~= "" or not source or source.type ~= "file" then
		return warn("Open a regular file first")
	end
	vim.cmd("checktime " .. buf)
	local root = root_for(from)
	local original = fs.basename(from)
	return snacks.picker.pick({
		title = "Move / Rename · " .. vim.fn.fnamemodify(root, ":~"),
		layout = "select",
		live = true,
		search = fs.relpath(root, from),
		finder = function(_, ctx)
			local prefix = ctx.filter.search:match("^.*/") or ""
			local dir = resolve(root, prefix)
			local items = {}
			for name, kind in fs.dir(dir) do
				local folder = kind == "directory"
					or (kind == "link" and vim.fn.isdirectory(fs.joinpath(dir, name)) == 1)
				table.insert(items, {
					text = name .. (folder and "/" or ""),
					dir = folder,
					text_hl = folder and "Directory" or nil,
					parent = dir,
				})
			end
			table.sort(items, function(a, b)
				if a.dir ~= b.dir then
					return a.dir
				end
				return a.text < b.text
			end)
			return items
		end,
		format = "text",
		win = {
			input = {
				keys = {
					["<Tab>"] = { "complete_dir", mode = { "i", "n" } },
				},
			},
		},
		actions = {
			complete_dir = function(picker, item)
				if not item or not item.dir then
					return
				end
				local prefix, name = picker.input:get():match("^(.-)([^/]*)$")
				if resolve(root, prefix) ~= item.parent then
					return
				end
				picker.input:set(nil, prefix .. item.text .. (name ~= "" and name or original))
				picker:find()
			end,
		},
		confirm = function(picker)
			local path = picker.input:get()
			if path == "" or path:sub(-1) == "/" then
				return warn("Include a filename")
			end
			local to = resolve(root, path)
			picker:close()
			vim.schedule(function()
				move(buf, from, to, source)
			end)
		end,
	})
end

return M
