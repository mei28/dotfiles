#!/usr/bin/osascript

# @raycast.schemaVersion 1
# @raycast.title Paco: Edit Selected Text
# @raycast.mode silent
# @raycast.packageName Paco
# @raycast.icon https://paco.tools/apple-touch-icon.png
# @raycast.description Edit the selected text or image in Paco, then copy

# Paco has no URL scheme, AppleScript dictionary, or App Intents, so the only way
# in is its trigger. Keep this in sync with Paco > Settings > Shortcuts, which is
# set to ⌘C C: hold ⌘ and press C twice. Two separate ⌘C presses do not trigger it.
# The first delay lets Raycast's window close, so the copy hits the selection in
# the app the user was in.
delay 0.2
tell application "System Events"
	key down command
	key code 8 -- C
	delay 0.1
	key code 8 -- C
	key up command
end tell
