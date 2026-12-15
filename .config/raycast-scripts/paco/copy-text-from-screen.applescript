#!/usr/bin/osascript

# @raycast.schemaVersion 1
# @raycast.title Paco: Copy Text from Screen
# @raycast.mode silent
# @raycast.packageName Paco
# @raycast.icon https://paco.tools/apple-touch-icon.png
# @raycast.description Select an area of the screen to copy its text

# Paco has no URL scheme, AppleScript dictionary, or App Intents, so the only way
# in is its global shortcut. Keep this in sync with Paco > Settings > Shortcuts (⌃⌘S).
# The delay lets Raycast's window close first, so Paco sees the app the user was in.
delay 0.2
tell application "System Events" to key code 1 using {control down, command down} -- S
