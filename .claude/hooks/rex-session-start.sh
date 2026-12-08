#!/usr/bin/env bash
# SessionStart hook for Claude Code and Codex: let Rex tell the agent which Rex session and
# pane it runs in. Replaces the hook "rex skill setup" installs, which silences every failure
# with `2>/dev/null || true` and so hid that it never ran while rex was off PATH.
#
# Usage (from a hook): rex-session-start.sh claude|codex
#
# Outside Rex there is nothing to tell, so it exits 0 without running rex. Inside herdr the
# pane belongs to herdr and Rex's idea of it would be wrong, so it also exits 0. Inside Rex,
# a failure of rex is the hook's failure.
set -euo pipefail

agent=${1:?usage: rex-session-start.sh claude|codex}

[ -n "${REX_BIN_DIR:-}" ] || exit 0
[ "${HERDR_ENV:-}" != 1 ] || exit 0

exec "$REX_BIN_DIR/rex" __internal session-start --agent "$agent"
