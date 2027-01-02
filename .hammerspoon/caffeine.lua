-- Keep the machine awake while the screen is locked and on AC power.
--
-- Locking with cmd+ctrl+q should not interrupt network connections or jobs
-- running in a terminal. Only idle *system* sleep is suppressed ("systemIdle" ==
-- caffeinate -i), so the display still sleeps and the screen stays locked.
--
-- Not on battery: a lock left overnight once ran for the whole 12h cap and took
-- the charge from 82% to 18%. There the 30-minute timer in nix-darwin's power.nix
-- applies, and `cafwake 2h` before locking covers a job that has to go on.
--
-- Closing the lid still sleeps the machine. Clamshell sleep is not an idle
-- sleep and no power assertion holds it off; keep the lid open, or dock to an
-- external display on AC.
--
-- The manual counterpart is `cafwake` / `caf` in configs/caffeinate.bash, for jobs
-- that run while the screen stays unlocked or on battery. The two assertions are
-- independent and stack harmlessly.

local M = {}

local CAP_SECONDS = 12 * 60 * 60

local timer = nil
local lockedSince = nil
local holding = false

local function remainingSeconds()
  if not lockedSince then
    return 0
  end
  return CAP_SECONDS - (hs.timer.secondsSinceEpoch() - lockedSince)
end

-- Brings the assertion in line with the lock, the power source, and the cap.
-- Every event goes through here. hs.timer runs on a clock that does not advance
-- while the system is asleep, so the timer is re-armed from the wall clock each
-- time; otherwise a suspend would stretch the cap.
local function sync(reason)
  if timer then
    timer:stop()
    timer = nil
  end

  local remaining = remainingSeconds()
  local shouldHold = remaining > 0 and hs.battery.powerSource() == "AC Power"
  if shouldHold then
    timer = hs.timer.doAfter(remaining, function()
      sync("cap reached")
    end)
  end

  -- The battery watcher also fires on every change in charge.
  if shouldHold == holding then
    return
  end
  holding = shouldHold
  hs.caffeinate.set("systemIdle", holding)
  print("caffeine: " .. (holding and "holding" or "released") .. " (" .. reason .. ")")
end

local screenWatcher = hs.caffeinate.watcher.new(function(event)
  if event == hs.caffeinate.watcher.screensDidLock then
    -- A second lock event must not extend the cap: the 12 hours run from the
    -- first lock, across any unplugging in between.
    lockedSince = lockedSince or hs.timer.secondsSinceEpoch()
    sync("locked")
  elseif event == hs.caffeinate.watcher.screensDidUnlock then
    lockedSince = nil
    sync("unlocked")
  elseif event == hs.caffeinate.watcher.systemDidWake then
    sync("woke")
  end
end)
screenWatcher:start()

local powerWatcher = hs.battery.watcher.new(function()
  sync("power source changed")
end)
powerWatcher:start()

-- Referenced from the module so that neither watcher is garbage-collected.
M.screenWatcher = screenWatcher
M.powerWatcher = powerWatcher

return M
