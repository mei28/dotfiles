-- Pure decision logic for Poppo's break cues. No hs.* dependencies so it can be
-- unit-tested with plain Lua; poppo.lua wires it to hs.pathwatcher and the screen.

local M = {}

local MINUTE_MS = 60000

-- state.json is Poppo's private format, so a field this file reads that has gone
-- missing means Poppo changed under us: say which one instead of guessing.
local function field(tbl, key, kind, path)
	local value = tbl[key]
	if type(value) ~= kind then
		error(string.format("Poppo state.json: %s must be a %s, got %s", path, kind, type(value)), 0)
	end
	return value
end

-- Poppo clears since_ms while the timer is paused (its menu bar then reads 中断).
local function isRunning(t)
	local since = t.since_ms
	if since ~= nil and type(since) ~= "number" then
		error("Poppo state.json: timer.since_ms must be a number or null, got " .. type(since), 0)
	end
	return since ~= nil
end

-- Breaks and focus rounds have a length; a Flow timer has none (limit_ms is null).
local TIMED = { Break = true, Focus = true }

local function timerSnapshot(t)
	local mode = field(t, "mode", "string", "timer.mode")
	return {
		mode = mode,
		started_ms = field(t, "started_ms", "number", "timer.started_ms"),
		limit_ms = TIMED[mode] and field(t, "limit_ms", "number", "timer.limit_ms") or nil,
		long_break = field(t, "long_break", "boolean", "timer.long_break"),
		running = isRunning(t),
	}
end

-- Reduces state.json to the fields the cues depend on.
function M.snapshot(state)
	local history = field(state, "history", "table", "history")
	local last = history[#history]
	return {
		timer = state.timer and timerSnapshot(state.timer),
		historyLen = #history,
		last = last and {
			mode = field(last, "mode", "string", "history[-1].mode"),
			completed = field(last, "completed", "boolean", "history[-1].completed"),
		},
	}
end

local function breakTimer(snap)
	local t = snap.timer
	if t and t.mode == "Break" then
		return t
	end
	return nil
end

-- Whether the break border should be on screen: only while the break is counting down.
function M.onBreak(snap)
	local rest = breakTimer(snap)
	return rest ~= nil and rest.running
end

-- Cues fire when Poppo's own chime does (src/chime.rs, Chimes::update): when a
-- break starts, and when a break runs to its end. prev is nil right after a
-- (re)load, so a reload never replays the current state as a cue.
function M.detect(prev, cur)
	if prev == nil then
		return nil
	end
	local rest = breakTimer(cur)
	local prevRest = breakTimer(prev)
	if rest and (prevRest == nil or prevRest.started_ms ~= rest.started_ms) then
		return { kind = "break_start", long = rest.long_break, minutes = rest.limit_ms / MINUTE_MS }
	end
	-- A break stopped by hand is saved with completed = false and gets no cue.
	local last = cur.last
	if cur.historyLen > prev.historyLen and last.mode == "Break" and last.completed then
		-- With auto-start on, Poppo starts the next focus in the same write;
		-- without it, the timer goes idle (nil). Only a focus round has minutes to show.
		local following = cur.timer
		return {
			kind = "break_end",
			focusMinutes = following and following.mode == "Focus" and following.limit_ms / MINUTE_MS or nil,
		}
	end
	return nil
end

-- Minutes come from milliseconds, so they are floats under Lua 5.4.
local function minutes(m)
	return string.format("%d", math.floor(m))
end

-- The text shown for a cue.
function M.message(event)
	if event.kind == "break_start" then
		return {
			title = (event.long and "Long break" or "Break") .. " · " .. minutes(event.minutes) .. " min",
			body = "Step away from the screen",
		}
	end
	if event.kind == "break_end" then
		if event.focusMinutes then
			return { title = "Focus · " .. minutes(event.focusMinutes) .. " min", body = "Break is over" }
		end
		return { title = "Break over", body = "Timer stopped" }
	end
	error("unknown Poppo cue: " .. tostring(event.kind), 0)
end

return M
