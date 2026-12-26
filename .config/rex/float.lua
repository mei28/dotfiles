-- Programs floated over the window for a quick look. toggle() opens one for the directory of
-- the focused pane, and closes it when it is already open in that window.
local M = {}

local TERMINAL = "com.superlogical.terminal"
local SHELL = "com.superlogical.terminal.shell"
-- Where the floating layer sits, as [x, y, w, h] fractions of the window.
local BOUNDS = { 0.08, 0.08, 0.84, 0.84 }
-- The program starts without the login shell, whose startup files take about half a second.
-- They also set PATH, so the places its own commands and git's hooks need are named here.
local PATHS = {
	os.getenv("HOME") .. "/.nix-profile/bin",
	"/run/current-system/sw/bin",
	"/opt/homebrew/bin",
}

-- The working directory of the program in the foreground of the block: the shell, or
-- whatever runs in it, such as Claude Code in the project it works on.
-- rex.block.call, not a rex.block(id) handle: the Rex.app build of 2026-12-17 no longer
-- makes rex.block callable, though Rex's documentation still shows the handle form.
-- name is the program that asks, for the error message.
function M.directory(name, block_id)
	local process, err = rex.block.call(TERMINAL, "process", { block_id = block_id })
	if process == nil then
		error(name .. ": cannot read the pane's process: " .. err, 0)
	end
	if not (process.foreground and process.foreground.cwd) then
		error(name .. ": the pane's process reports no working directory", 0)
	end
	return process.foreground.cwd
end

-- The window that holds block_id, and the first block in it whose label is in labels.
local function window_and_open_pane(name, labels, block_id)
	local list, err = rex.session.list_blocks({})
	if list == nil then
		error(name .. ": cannot list the panes: " .. err, 0)
	end
	local window
	for _, block in ipairs(list.blocks) do
		if block.block_id == block_id then
			window = block.window_id
		end
	end
	for _, block in ipairs(list.blocks) do
		if labels[block.label] and block.window_id == window then
			return window, block.block_id
		end
	end
	return window, nil
end

-- Closes the float in this window whose label is in labels, such as { diffdeck = true }.
-- Returns nil when there is none. It does not ask for a directory: a program started without
-- the login shell shows in Rex as root's `login`, whose directory cannot be read.
function M.close(name, ctx, labels)
	local _, open = window_and_open_pane(name, labels, ctx.block_id)
	if not open then
		return nil
	end
	local closed, err = rex.call("block.close", { session_id = ctx.session_id, block_id = open })
	if closed == nil then
		error(name .. ": cannot close the floating pane: " .. err, 0)
	end
	return { closed = open }
end

-- program.name is for error messages and program.label marks its pane. program.command
-- takes the focused pane's directory and returns the command and the directory to run it in.
function M.toggle(ctx, program)
	local name = program.name
	local labels = { [program.label] = true }
	local closed = M.close(name, ctx, labels)
	if closed then
		return closed
	end

	local window = window_and_open_pane(name, labels, ctx.block_id)
	local command, cwd = program.command(M.directory(name, ctx.block_id))
	local layer, err = rex.session.new_layer({
		window_id = window,
		bounds = BOUNDS,
		focus = true,
		layout = rex.layout.block({
			flavor = SHELL,
			label = program.label,
			options = {
				command = command,
				cwd = cwd,
				shell = "none",
				path_prepend = PATHS,
				env = { EDITOR = "nvim" },
			},
		}),
	})
	if layer == nil then
		error(name .. ": cannot open the floating pane: " .. err, 0)
	end
	return { opened = cwd }
end

return M
