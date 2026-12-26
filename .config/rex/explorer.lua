-- Rex Explorer (https://github.com/bingryan/rex-explorer), installed by modules/rex-tools.nix:
-- the changes, commits and branches of a repository, floated over the window on ctrl+q g.
-- pkgs/rex-explorer-float.patch gives it DiffDeck's keys: Right opens a file or commit in
-- the same pane, Left goes back, Esc and q close it. Outside a repository, such as in a folder
-- that holds several, the key opens DiffDeck instead, which lists every repository below.
--
-- Its own `setup` and `upgrade` commands rewrite init.lua and replace the patched program, so
-- neither is used here.
--
-- This file is not named rex-explorer.lua because the module it loads has that name.

local diffdeck = require("diffdeck")
local float = require("float")
local git = require("git")

-- Rex's server does not have the Nix profile on its PATH.
local PROFILE = os.getenv("HOME") .. "/.nix-profile"
local PROGRAM = PROFILE .. "/bin/rex-explorer"
local LUA = PROFILE .. "/share/rex-explorer/lua"

package.path = LUA .. "/?.lua;" .. LUA .. "/?/init.lua;" .. package.path

-- Loaded for the dialogs the Git view asks through, such as a commit message.
local explorer = require("rex-explorer")
-- setup() starts the program to look for Rex Explorer's own plugins, which are not used
-- here, and every load of this config would wait for it.
explorer.plugin_actions = function()
	return {}
end
explorer.setup({
	command = PROGRAM,
	-- No sidebar beside the panes, on a key or by itself: its session list holds up every
	-- key for about a second. The floated Git view does not read that list.
	panel_key = false,
	panel = false,
	panel_tabs = false,
})

rex.action({
	name = "explorer_git_toggle",
	title = "Toggle Git Overview",
	description = "Float Rex Explorer's Git view over the window for the focused pane's repository, or DiffDeck outside one, or close it.",
	keywords = "git changes commits branches history",
	run = function(ctx)
		local closed = float.close("Rex Explorer", ctx, { ["explorer-git"] = true, diffdeck = true })
		if closed then
			return closed
		end
		if not git.root("Rex Explorer", float.directory("Rex Explorer", ctx.block_id)) then
			return diffdeck.toggle(ctx)
		end
		return float.toggle(ctx, {
			name = "Rex Explorer",
			label = "explorer-git",
			command = function(dir)
				local command = {
					PROGRAM, "panel", "--float", "--view", "git",
					"--refresh", "5", "--session", ctx.session_id,
				}
				return command, dir
			end,
		})
	end,
})

-- On the leader, like the pane keys in keys.lua. Rex takes ctrl+q before the program,
-- so the same key also closes the view while it has the focus.
rex.bind("ctrl+q>g", "explorer_git_toggle")
