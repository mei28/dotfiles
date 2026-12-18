-- Started by the home-manager launchd agent instead (profiles/macos.nix), which waits
-- for the Nix store; as a Login Item it can start before ~/.hammerspoon resolves.
hs.autoLaunch(false)

require('window')
require('ime')
require('launch')
require('grayscale')
require('enterSwap')
require('caffeine')
-- disabled: kanata is off (enableKanata = false in nix-darwin/config/kanata.nix), which
-- removes the LaunchDaemon plist, so the HRM toggle and daemon controls have nothing to
-- talk to. Re-enable this together with that flag.
-- require('kanata')
-- disabled: Claude/Codex limit HUD is unused for now (re-enable to restore the menubar item)
-- require('wabi')


-- reload config
hs.hotkey.bind({ 'alt', 'ctrl' }, 'r', function()
  hs.reload()
end)

-- reload notification: confirm visually that a reload happened, and mark the
-- debug log so later analysis can tell reloads apart from eventtap stalls
hs.alert.show("Hammerspoon reloaded", 0.8)
do
  local f = io.open(os.getenv("HOME") .. "/.hammerspoon_ime_debug.log", "a")
  if f then
    f:write(os.date("%Y-%m-%d %H:%M:%S") .. " config reloaded\n")
    f:close()
  end
end

-- Poppo is installed only on babalab-mac (nix-darwin/hosts/babalab-mac.nix), while
-- this config is shared by every macOS host. Loaded after the reload hotkey because
-- poppo.lua raises when Poppo's state file changes shape, and that must not leave
-- alt+ctrl+r unbound.
if hs.fs.attributes("/Applications/Poppo.app") then
  require('poppo')
end

-- visible key
-- hs.eventtap.new({ hs.eventtap.event.types.keyDown, hs.eventtap.event.types.systemDefined },
--   function(event)
--     local type = event:getType()
--     if type == hs.eventtap.event.types.keyDown then
--       print(hs.keycodes.map[event:getKeyCode()])
--     elseif type == hs.eventtap.event.types.systemDefined then
--       local t = event:systemKey()
--       if t.down then
--         print("System key: " .. t.key)
--       end
--     end
--   end):start()

