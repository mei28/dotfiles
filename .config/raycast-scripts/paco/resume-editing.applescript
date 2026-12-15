#!/usr/bin/osascript

# @raycast.schemaVersion 1
# @raycast.title Paco: Resume Editing
# @raycast.mode silent
# @raycast.packageName Paco
# @raycast.icon https://paco.tools/apple-touch-icon.png
# @raycast.description Pick up where you left off after switching to another app

# Paco has no URL scheme, AppleScript dictionary, or App Intents, so the only way
# in is its global shortcut. Keep this in sync with Paco > Settings > Shortcuts (⇧⌘E).
# The delay lets Raycast's window close first, so Paco sees the app the user was in.
delay 0.2
tell application "System Events" to key code 14 using {shift down, command down} -- E
