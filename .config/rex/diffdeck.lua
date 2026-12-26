-- DiffDeck (https://github.com/sab1tm/diffdeck), installed by modules/rex-tools.nix: the
-- uncommitted changes of a repository, floated over the window for a quick look.
--
-- The "Toggle DiffDeck" action opens DiffDeck for the repository that holds the focused
-- pane's directory, at its top level, so a pane in any subfolder shows the whole repository.
-- DiffDeck only looks below the folder it is given. A pane outside any Git repository, such
-- as Claude Code working across the repositories of one folder, opens DiffDeck at its own
-- directory, and DiffDeck lists every repository below it. DiffDeck walks and watches every
-- folder below, so a directory as large as the home directory is slow to show. Running the
-- action again in the same window, or quitting DiffDeck with q, closes it.

local float = require("float")

-- The folder to open DiffDeck at: the top level of the Git repository that holds dir, or
-- dir itself when no repository holds it. Only git's "not a git repository" counts as the
-- latter; any other git failure stops the action.
local function folder_to_show(dir)
	local result, err = rex.exec({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { timeout = 10 })
	if result == nil then
		error("DiffDeck: cannot run git: " .. err, 0)
	end
	if result.ok then
		return (result.stdout:gsub("%s+$", ""))
	end
	if result.stderr:find("not a git repository", 1, true) then
		return dir
	end
	error("DiffDeck: git rev-parse failed in " .. dir .. ": " .. result.stderr, 0)
end

rex.action({
	name = "diffdeck_toggle",
	title = "Toggle DiffDeck",
	description = "Float DiffDeck over the window for the focused pane's Git repository, or the repositories below its directory, or close it.",
	keywords = "git diff changes review",
	run = function(ctx)
		return float.toggle(ctx, {
			name = "DiffDeck",
			label = "diffdeck",
			command = function(dir)
				local root = folder_to_show(dir)
				return { "diffdeck", root }, root
			end,
		})
	end,
})

-- On the leader, like the pane keys in keys.lua. Rex takes ctrl+q before the program,
-- so the same key also closes DiffDeck while it has the focus.
rex.bind("ctrl+q>g", "diffdeck_toggle")
