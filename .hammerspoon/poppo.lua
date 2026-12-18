-- Screen cues for Poppo's breaks.
--
-- Poppo (menu bar Pomodoro timer, nwiizo/poppo) marks the start and end of a
-- break only with a cuckoo chime at a fixed volume, which is easy to miss. This
-- watches Poppo's state file and shows the same moments on screen. The decision
-- logic lives in poppo_core.lua.
--
-- Loaded from init.lua only where Poppo.app is installed (babalab-mac).
-- Preview a cue from the Hammerspoon console:
--   require('poppo').show({ kind = "break_start", long = false, minutes = 5 })
--   require('poppo').show({ kind = "break_end", focusMinutes = 25 })

local core = require("poppo_core")

-- Which cues to show. Edit and reload Hammerspoon (alt+ctrl+r) to switch.
local CONFIG = {
	overlay = true, -- full-screen curtain when a break starts and ends; click or Esc closes it
	border = true, -- colored frame around every screen while a break counts down (not while paused)
	notification = true, -- Notification Center entry when a break starts and ends
}

-- Same green and yellow as wabi.lua.
local COLORS = {
	rest = { hex = "#7bd88f" },
	focus = { hex = "#f6c177" },
	text = { hex = "#f4f4f5" },
	muted = { hex = "#a1a1aa" },
	backdrop = { hex = "#111111", alpha = 0.80 },
}

local BORDER_WIDTH = 10

-- Handwritten face that ships with macOS.
local FONT = "Noteworthy-Bold"

local STATE_DIR = os.getenv("HOME") .. "/Library/Application Support/Poppo"
local STATE_PATH = STATE_DIR .. "/state.json"

local M = {}

-- Above ordinary windows, on every Space, and over full-screen apps.
local function onTop(canvas)
	return canvas
		:level(hs.canvas.windowLevels.overlay)
		:behaviorAsLabels({ "canJoinAllSpaces", "stationary", "fullScreenAuxiliary" })
end

-- Full-screen curtain ---------------------------------------------------------

local curtains = {}
local escape = nil

local function closeOverlay()
	for _, c in ipairs(curtains) do
		c:delete()
	end
	curtains = {}
	escape:disable()
end

escape = hs.hotkey.new({}, "escape", closeOverlay)

local function text(value, size, color, y, h)
	return {
		type = "text",
		text = value,
		textFont = FONT,
		textSize = size,
		textColor = color,
		textAlignment = "center",
		frame = { x = "0%", y = y, w = "100%", h = h },
	}
end

local function showOverlay(msg, color)
	closeOverlay()
	for _, screen in ipairs(hs.screen.allScreens()) do
		local c = onTop(hs.canvas.new(screen:fullFrame()))
		c:appendElements(
			{ type = "rectangle", action = "fill", fillColor = COLORS.backdrop },
			{
				type = "rectangle",
				action = "stroke",
				strokeColor = color,
				strokeWidth = BORDER_WIDTH * 3,
			},
			-- Noteworthy's line is 1.6 times its size (192pt at 120pt), so the title
			-- frame takes 24% to hold one line on a 956pt-tall laptop screen.
			text(msg.title, 120, color, "28%", "24%"),
			text(msg.body, 40, COLORS.text, "53%", "10%"),
			text("click or esc to dismiss", 22, COLORS.muted, "80%", "6%")
		)
		c:clickActivating(false)
		c:canvasMouseEvents(true)
		-- Deleting a canvas from inside its own mouse callback is not safe, so
		-- close on the next run loop pass.
		c:mouseCallback(function()
			hs.timer.doAfter(0, closeOverlay)
		end)
		c:show()
		table.insert(curtains, c)
	end
	escape:enable()
end

-- Break border ----------------------------------------------------------------

local borders = {}

local function hideBorder()
	for _, c in ipairs(borders) do
		c:delete()
	end
	borders = {}
end

-- Without a mouse callback a canvas lets clicks through to the windows below.
local function showBorder()
	hideBorder()
	for _, screen in ipairs(hs.screen.allScreens()) do
		local c = onTop(hs.canvas.new(screen:fullFrame()))
		c:appendElements({
			type = "rectangle",
			action = "stroke",
			strokeColor = COLORS.rest,
			strokeWidth = BORDER_WIDTH * 2, -- half of the stroke falls outside the screen
		})
		c:show()
		table.insert(borders, c)
	end
end

local function setBorder(on)
	if not CONFIG.border then
		return
	end
	if on and #borders == 0 then
		showBorder()
	elseif not on and #borders > 0 then
		hideBorder()
	end
end

-- Cues ------------------------------------------------------------------------

function M.show(event)
	local msg = core.message(event)
	local color = event.kind == "break_start" and COLORS.rest or COLORS.focus
	if CONFIG.overlay then
		showOverlay(msg, color)
	end
	if CONFIG.notification then
		hs.notify
			.new({ title = "Poppo", subTitle = msg.title, informativeText = msg.body, withdrawAfter = 0 })
			:send()
	end
end

-- State file watching ---------------------------------------------------------

local prev = nil

local function readSnapshot()
	local state = hs.json.read(STATE_PATH)
	if state == nil then
		error("Poppo: cannot read " .. STATE_PATH, 0)
	end
	return core.snapshot(state)
end

local function refresh()
	local cur = readSnapshot()
	local event = core.detect(prev, cur)
	prev = cur
	setBorder(core.onBreak(cur))
	if event then
		M.show(event)
	end
end

-- An error inside a watcher callback, or while init.lua loads this file, only
-- reaches the console, so put it on screen as well before raising it.
local function loud(fn)
	return function(...)
		local ok, err = pcall(fn, ...)
		if not ok then
			hs.alert.show("Poppo cue: " .. tostring(err), 8)
			error(err, 0)
		end
	end
end

-- Poppo writes a temporary file and renames it over state.json, so only events
-- that name state.json mean a new state.
local function onChange(paths)
	for _, path in ipairs(paths) do
		if path:sub(-#"/state.json") == "/state.json" then
			refresh()
			return
		end
	end
end

loud(function()
	if hs.fs.attributes(STATE_DIR, "mode") ~= "directory" then
		error("Poppo: " .. STATE_DIR .. " does not exist; launch Poppo once to create it", 0)
	end
	-- Before Poppo's first save there is no state yet, and so nothing to compare.
	if hs.fs.attributes(STATE_PATH) then
		refresh()
	end
end)()

M.watcher = hs.pathwatcher.new(STATE_DIR, loud(onChange)):start()

M.screenWatcher = hs.screen.watcher
	.new(loud(function()
		if #borders > 0 then
			showBorder()
		end
	end))
	:start()

return M
