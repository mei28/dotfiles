-- DiffDeck (https://github.com/sab1tm/diffdeck), installed by modules/rex-tools.nix: the
-- uncommitted changes of a repository, floated over the window for a quick look.
--
-- The "Toggle DiffDeck" action opens DiffDeck for the repository that holds the focused
-- pane's directory, at its top level, so a pane in any subfolder shows the whole repository.
-- DiffDeck only looks below the folder it is given. Running the action again in the same
-- window, or quitting DiffDeck with q, closes it. A pane outside any Git repository gets an
-- error instead: DiffDeck would walk everything below, which in the home directory is a lot.

local LABEL = "diffdeck"
local SHELL = "com.superlogical.terminal.shell"
-- Where the floating layer sits, as [x, y, w, h] fractions of the window.
local BOUNDS = { 0.08, 0.08, 0.84, 0.84 }

-- The working directory of the program in the foreground of the block: the shell, or
-- whatever runs in it, such as Claude Code in the project it works on.
local function directory(block)
	local process, err = block:process({})
	if process == nil then
		error("DiffDeck: cannot read the pane's process: " .. err, 0)
	end
	if not (process.foreground and process.foreground.cwd) then
		error("DiffDeck: the pane's process reports no working directory", 0)
	end
	return process.foreground.cwd
end

-- The top level of the Git repository that holds dir.
local function repository_root(dir)
	local result, err = rex.exec({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { timeout = 10 })
	if result == nil then
		error("DiffDeck: cannot run git: " .. err, 0)
	end
	if not result.ok then
		error("DiffDeck: " .. dir .. " is not inside a Git repository", 0)
	end
	return (result.stdout:gsub("%s+$", ""))
end

-- The window that holds block_id, and the DiffDeck block in it if there is one.
local function window_and_open_pane(block_id)
	local list, err = rex.session.list_blocks({})
	if list == nil then
		error("DiffDeck: cannot list the panes: " .. err, 0)
	end
	local window
	for _, block in ipairs(list.blocks) do
		if block.block_id == block_id then
			window = block.window_id
		end
	end
	for _, block in ipairs(list.blocks) do
		if block.label == LABEL and block.window_id == window then
			return window, block.block_id
		end
	end
	return window, nil
end

rex.action({
	name = "diffdeck_toggle",
	title = "Toggle DiffDeck",
	description = "Float DiffDeck over the window for the focused pane's Git repository, or close it.",
	keywords = "git diff changes review",
	run = function(ctx)
		local window, open = window_and_open_pane(ctx.block_id)
		if open then
			rex.block(open):close()
			return { closed = open }
		end

		local root = repository_root(directory(rex.block(ctx.block_id)))
		local layer, err = rex.session.new_layer({
			window_id = window,
			bounds = BOUNDS,
			focus = true,
			layout = rex.layout.block({
				flavor = SHELL,
				label = LABEL,
				options = { command = { "diffdeck", root }, cwd = root },
			}),
		})
		if layer == nil then
			error("DiffDeck: cannot open the floating pane: " .. err, 0)
		end
		return { opened = root }
	end,
})

-- On the leader, like the pane keys in keys.lua. Rex takes ctrl+q before the program,
-- so the same key also closes DiffDeck while it has the focus.
rex.bind("ctrl+q>g", "diffdeck_toggle")
