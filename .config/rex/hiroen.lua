-- hiroen (https://github.com/mei28/hiroen), installed by modules/rex-tools.nix: the changes,
-- commits, branches and worktrees of a repository, floated over the window on ctrl+q g. It only
-- reads. Right opens a row in the same pane, Left goes back, Esc and q close it. Outside a
-- repository, such as in a folder that holds several, the key opens DiffDeck instead, which
-- lists every repository below.

local diffdeck = require("diffdeck")
local float = require("float")
local git = require("git")

rex.action({
	name = "hiroen_toggle",
	title = "Toggle Git Overview",
	description = "Float hiroen over the window for the focused pane's repository, or DiffDeck outside one, or close it.",
	keywords = "hiroen git changes commits branches worktrees history",
	run = function(ctx)
		local closed = float.close("hiroen", ctx, { hiroen = true, diffdeck = true })
		if closed then
			return closed
		end
		if not git.root("hiroen", float.directory("hiroen", ctx.block_id)) then
			return diffdeck.toggle(ctx)
		end
		return float.toggle(ctx, {
			name = "hiroen",
			label = "hiroen",
			command = function(dir)
				return { "hiroen" }, dir
			end,
		})
	end,
})

-- On the leader, like the pane keys in keys.lua. Rex takes ctrl+q before the program,
-- so the same key also closes the view while it has the focus.
rex.bind("ctrl+q>g", "hiroen_toggle")
