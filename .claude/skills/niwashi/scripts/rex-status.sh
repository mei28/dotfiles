#!/usr/bin/env bash
# Report Rex agent status for the agents a niwashi run owns.
#
# Usage:
#   rex-status.sh [--registered|--wait] [--timeout SECONDS] --session SESSION <name>...
#
# A name is the label of the block (terminal pane) the agent runs in, inside the run's Rex
# session. references/rex.md sets that label to the branch name when it opens the tab.
#
# Output: one `name<TAB>status<TAB>block_id` line per requested name, in the order given.
#   missing   no block has that label, or the agent exited and the shell is back in front
#   starting  a program is in front but has not reported a status yet
#   idle | working | done | blocked | error   the status the agent reported (OSC 7501)
#
# Every rex call passes -s: rex looks for a block only in the caller's own session otherwise,
# even given a full block id, and niwashi runs its agents in a session of their own.
#
# A status record counts only while its owner is the block's foreground process. Rex keeps
# the last record after the program exits, so a record whose owner left is stale.
#
# Modes and exit codes (the same contract as herdr-status.sh):
#   (default)     print one snapshot; exit 0
#   --registered  poll until every name has a live status; 0, or 1 on timeout
#   --wait        poll until someone needs a human (blocked or error: 3), everyone settled
#                 (idle or done: 0), or the timeout passes while someone is working (2)
#   1             usage error, rex missing, or a rex call failed
#
# The default --wait timeout fits a foreground Bash call. niwashi runs --wait in the background
# with --timeout 1800 instead; exit 2 then means 30 minutes without a change, worth one message
# to the user before waiting again.
set -euo pipefail

mode="snapshot"
timeout=""
session=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --wait) mode="wait"; shift ;;
    --registered) mode="registered"; shift ;;
    --timeout) timeout=$2; shift 2 ;;
    --session) session=$2; shift 2 ;;
    --) shift; break ;;
    -*) echo "unknown option: $1" >&2; exit 1 ;;
    *) break ;;
  esac
done

usage="usage: rex-status.sh [--registered|--wait] [--timeout SECONDS] --session SESSION <name>..."
if [ -z "$session" ]; then
  echo "--session is required. $usage" >&2
  exit 1
fi
if [ "$#" -eq 0 ]; then
  echo "$usage" >&2
  exit 1
fi
if ! command -v rex >/dev/null 2>&1; then
  echo "rex is not on PATH. Inside Rex, .bashrc puts \$REX_BIN_DIR on it; open a new shell." >&2
  exit 1
fi

if [ -z "$timeout" ]; then
  case "$mode" in
    registered) timeout=60 ;;
    *) timeout=100 ;;
  esac
fi

snapshot() {
  python3 - "$session" "$@" <<'PY'
import json
import subprocess
import sys

SHELLS = {"bash", "zsh", "sh", "dash", "fish", "nu", "elvish", "login"}


def rex(*args):
    out = subprocess.run(["rex", *args], check=True, capture_output=True, text=True)
    return json.loads(out.stdout)


session, wanted = sys.argv[1], sys.argv[2:]
by_label = {}
for b in rex("block", "ls", "-s", session, "--json", "--short=false")["blocks"]:
    by_label.setdefault(b["label"], []).append(b["block_id"])

for name in wanted:
    blocks = by_label.get(name, [])
    if len(blocks) > 1:
        sys.exit(f"label {name!r} names {len(blocks)} blocks in session {session}: {', '.join(blocks)}")
    if not blocks:
        print(f"{name}\tmissing\t-")
        continue
    block = blocks[0]
    foreground = rex("block", "call", "-s", session, "-b", block, "process")["foreground"]
    live = [r for r in rex("block", "call", "-s", session, "-b", block, "program_status")["records"]
            if (r.get("owner") or {}).get("pid") == foreground["pid"]]
    if live:
        status = live[0]["state"]
    elif foreground["name"] in SHELLS:
        status = "missing"
    else:
        status = "starting"
    print(f"{name}\t{status}\t{block}")
PY
}

has_attention() {
  awk -F'\t' '$2 == "blocked" || $2 == "error" { found = 1 } END { exit !found }'
}

has_pending() {
  awk -F'\t' '$2 == "working" || $2 == "missing" || $2 == "starting" { found = 1 } END { exit !found }'
}

has_unregistered() {
  awk -F'\t' '$2 == "missing" || $2 == "starting" { found = 1 } END { exit !found }'
}

deadline=$((SECONDS + timeout))

case "$mode" in
  snapshot)
    snapshot "$@"
    ;;
  registered)
    while :; do
      out=$(snapshot "$@")
      if ! printf '%s\n' "$out" | has_unregistered; then
        printf '%s\n' "$out"
        exit 0
      fi
      if [ "$SECONDS" -ge "$deadline" ]; then
        printf '%s\n' "$out"
        echo "agent did not register within ${timeout}s" >&2
        exit 1
      fi
      sleep 1
    done
    ;;
  wait)
    while :; do
      out=$(snapshot "$@")
      if printf '%s\n' "$out" | has_attention; then
        printf '%s\n' "$out"
        exit 3
      fi
      if ! printf '%s\n' "$out" | has_pending; then
        printf '%s\n' "$out"
        exit 0
      fi
      if [ "$SECONDS" -ge "$deadline" ]; then
        printf '%s\n' "$out"
        exit 2
      fi
      sleep 2
    done
    ;;
esac
