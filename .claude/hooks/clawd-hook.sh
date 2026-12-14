#!/usr/bin/env bash
# Run a Clawd on Desk hook where Clawd is installed.
#
# Usage (from a hook): clawd-hook.sh <hook script in the app> [args...]
#   e.g. clawd-hook.sh clawd-hook.js PostToolUse    (Claude Code)
#
# .claude/settings.json is shared by every host, but Clawd on Desk is a macOS app installed on
# some of them. Where the app is missing there is nothing to notify, so this exits 0 without
# running node. Where it is installed, a failure of the hook is the hook's failure. CLAWD_APP
# and CLAWD_NODE exist so tests can point at stand-ins.
#
# Codex's hooks do not come through here: Clawd rewrites any entry of its own in
# ~/.codex/hooks.json that differs from the command it would write, so .codex/hooks.json holds
# that command and modules/codex.nix leaves it out where Clawd is not installed.
set -euo pipefail

hook=${1:?usage: clawd-hook.sh <hook script> [args...]}
shift

app=${CLAWD_APP:-"/Applications/Clawd on Desk.app"}
node=${CLAWD_NODE:-/usr/local/bin/node}

[ -d "$app" ] || exit 0

exec "$node" "$app/Contents/Resources/app.asar.unpacked/hooks/$hook" "$@"
