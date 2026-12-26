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
local git = require("git")

local M = {}

function M.toggle(ctx)
	return float.toggle(ctx, {
		name = "DiffDeck",
		label = "diffdeck",
		command = function(dir)
			local root = git.root("DiffDeck", dir) or dir
			return { "diffdeck", root }, root
		end,
	})
end

rex.action({
	name = "diffdeck_toggle",
	title = "Toggle DiffDeck",
	description = "Float DiffDeck over the window for the focused pane's Git repository, or the repositories below its directory, or close it.",
	keywords = "git diff changes review",
	run = M.toggle,
})

-- No key: ctrl+q g opens Rex Explorer's Git view (explorer.lua). DiffDeck stays in the
-- palette for a folder of several repositories, which that view does not show.

return M
