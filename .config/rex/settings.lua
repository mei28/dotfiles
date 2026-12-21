-- Settings of Rex for Mac, following ~/.config/wezterm except for the themes, which
-- are Rex's own (themes/shigure-light and themes/shigure-dark). The app keeps these itself,
-- not in init.lua, so the apply_settings action sets them one by one. Run it as
-- "Apply Settings" from the command palette: the app refuses actions sent from
-- the CLI unless Remote Control is on.
--
-- Not set, because Rex has no matching setting: WezTerm's random background image,
-- the opacity toggle, the right status bar, the copy-mode cursor color, and the
-- wider right padding (Rex pads left and right alike).
-- The shell is left empty, so Rex starts the login shell, as WezTerm's default_prog
-- did with ~/.nix-profile/bin/bash -l.

local themes = os.getenv("HOME") .. "/.config/rex/themes/"

-- Applied in order. An imported theme lands in the slot of the current scheme, so each
-- import follows a switch to its scheme. Auto then follows the macOS appearance.
local settings = {
	{ "client.setting.interface.appearance.scheme", { value = "light" } },
	{ "client.theme.import", { path = themes .. "shigure-light" } },
	{ "client.setting.interface.appearance.scheme", { value = "dark" } },
	{ "client.theme.import", { path = themes .. "shigure-dark" } },
	{ "client.setting.interface.appearance.scheme", { value = "auto" } },
	{ "client.setting.terminal.typography.font", { value = "UDEV Gothic" } },
	{ "client.setting.terminal.advanced_fonts.fallback_fonts", { value = "Hack Nerd Font Mono, Source Han Code JP" } },
	{ "client.setting.terminal.typography.size", { value = 16 } },
	-- WezTerm's macOS default: the left option key is Alt, the right one composes characters.
	{ "client.setting.terminal.keyboard.option", { value = "left_sends_alt" } },
	{ "client.setting.interface.pane_padding.horizontal", { value = 20 } },
	-- Smaller than WezTerm's 20: while pane headers show, Rex puts this padding only
	-- below the text, where the leftover of the last row already goes.
	{ "client.setting.interface.pane_padding.vertical", { value = 4 } },
	-- WezTerm paints the padding with the theme background. Rex's default lets a
	-- full-screen program color it from the edge cells, which stretches Neovim's
	-- tabline, statusline, and sign column into the padding.
	{ "client.setting.interface.pane_padding.color", { value = "off" } },
	-- WezTerm dims inactive panes (inactive_pane_hsb).
	{ "client.setting.interface.active_panes.fade", { value = "both" } },
}

rex.action({
	name = "apply_settings",
	title = "Apply Settings",
	description = "Set the Mac app's settings to the values in settings.lua.",
	run = function()
		for _, setting in ipairs(settings) do
			rex.client.queue(setting[1], setting[2])
		end
	end,
})
