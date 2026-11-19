#!/usr/bin/env bash
# move-window-back-and-forth: Send the focused window to the workspace that
# workspace-back-and-forth would switch to, and follow it there.
# AeroSpace cannot report the previously focused workspace without switching,
# so the script switches first and reads the focused workspace afterwards.
set -euo pipefail

window_id=$(aerospace list-windows --focused --format '%{window-id}')
aerospace workspace-back-and-forth
target=$(aerospace list-workspaces --focused)
aerospace move-node-to-workspace --window-id "$window_id" "$target"
aerospace focus --window-id "$window_id"
