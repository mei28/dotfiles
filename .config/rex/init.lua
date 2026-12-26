-- Rex configuration. keys.lua follows WezTerm's key bindings; close.lua binds the
-- closing keys, which ask first; settings.lua holds the Mac app's settings and the
-- action that applies them; explorer.lua and diffdeck.lua float Rex Explorer's Git view
-- and DiffDeck over the window, through float.lua.
require("keys")
require("close")
require("settings")
require("diffdeck")
require("explorer")
