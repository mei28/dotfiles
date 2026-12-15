#!/usr/bin/osascript

# @raycast.schemaVersion 1
# @raycast.title Paco: Pick Color from Screen
# @raycast.mode silent
# @raycast.packageName Paco
# @raycast.icon https://paco.tools/apple-touch-icon.png
# @raycast.description Use the eyedropper to copy or edit any color on screen

# Paco has no URL scheme, AppleScript dictionary, or App Intents, so the only way
# in is its global shortcut. Keep this in sync with Paco > Settings > Shortcuts (⌃⌘C).
# The delay lets Raycast's window close first, so Paco sees the app the user was in.
delay 0.2
tell application "System Events" to key code 8 using {control down, command down} -- C
