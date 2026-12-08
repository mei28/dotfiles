# niwashi on herdr

The operations SKILL.md names, written for herdr 0.9.5. herdr's own concepts and CLI are in
the `herdr` skill; read it before the first control command. `codex-implement` uses the same
operations for its supervised lane.

## Preflight

```bash
[ "${HERDR_ENV:-}" = 1 ]
command -v herdr
herdr status          # server running, and client and server on the same version
```

## Agent kinds

Any kind `herdr agent start --help` lists, for example `claude`, `codex`, `opencode`, `agy`.
herdr detects each through its integration hook; `herdr integration status` shows which are
installed.

## Names

Agent names resolve across the whole herdr instance, not per repository. Check
`herdr agent list` before starting; if another run holds the name, prefix the repository name
(`dotfiles-i123-fix-lint`).

## Layout

One herdr workspace per worktree, labeled with the branch. The user finds a task by that label
in herdr's sidebar.

## open: a worktree

```bash
OPEN=$(herdr worktree open --cwd "$(git rev-parse --show-toplevel)" --path "$WT" \
  --label "$BRANCH" --no-focus) || exit 1
read -r WS PANE REUSED <<<"$(printf '%s' "$OPEN" | python3 -c '
import sys, json
r = json.load(sys.stdin)["result"]
print(r["workspace"]["workspace_id"], r["root_pane"]["pane_id"], str(r["already_open"]).lower())
')"
if [ "$REUSED" = "true" ]; then
  PANE=$(herdr tab create --workspace "$WS" --cwd "$WT" --label "$BRANCH" --no-focus |
    python3 -c 'import sys,json; print(json.load(sys.stdin)["result"]["root_pane"]["pane_id"])') || exit 1
fi
```

- herdr's control commands print JSON by default; 0.9.5 has no `--json` flag on `worktree open`.
- `worktree open` always creates a root shell pane; the agent runs in it, so the workspace
  stays at one pane.
- Pass `--cwd`: without an active workspace to infer the repository from, the call fails with
  `invalid_request`.
- `already_open: true` means the path already has a workspace whose pane someone else is using.
  Give this task its own tab in it instead.

Location for the ledger: the workspace id `$WS` and the pane `$PANE`.

## open: beside the calling pane (codex-implement)

```bash
PANE=$(herdr pane split --current --direction right --cwd "$PWD" --no-focus |
  python3 -c 'import sys,json; print(json.load(sys.stdin)["result"]["pane"]["pane_id"])')
```

## start

```bash
herdr agent start "$NAME" --kind "$KIND" --pane "$PANE"
~/.claude/skills/niwashi/scripts/herdr-status.sh --registered "$NAME"
```

`agent start` launches the agent inside the pane's shell, attaches the name, and returns once
herdr detects the agent ready for input (30 s default). The pane stays a shell pane: Ctrl-Z or
the agent exiting leaves it standing, and the name is cleared when the agent exits. If the
agent blocks during startup, such as the folder-trust prompt in a fresh worktree, the call
fails with `agent_not_ready`, but the name is registered and supervision reports `blocked`.

Before the first brief, the agent has to be idle:

```bash
~/.claude/skills/niwashi/scripts/herdr-status.sh --wait --timeout 60 "$NAME"
```

Exit 3 means it is waiting for a human; hand the prompt to the user and run the wait again
after they answer.

## send: one line

```bash
herdr agent prompt "$NAME" "Read .tmp/niwashi/brief.md and follow it."
```

`agent prompt` writes the text and Enter as one submission. It refuses an agent waiting at an
approval or question with `agent_blocked`; resolve that first. A timeout does not prove the
line was never delivered, so read the screen before sending it again.

## read

```bash
herdr agent read "$NAME" --source recent-unwrapped --lines 120
```

## keys: relay an answer the user asked you to send

```bash
herdr agent send-keys "$NAME" <key>...     # e.g. enter, esc, down
```

## status

```bash
~/.claude/skills/niwashi/scripts/herdr-status.sh [--registered|--wait] [--timeout SECONDS] <name>...
```

No environment arguments. Exit codes are in SKILL.md step 6.

## Listing for recovery

```bash
herdr agent list
herdr workspace list
```

## close (only when the user says so)

```bash
herdr workspace close "$WS"
```

This closes every pane in the workspace. Read `$WS` again from `herdr workspace list` or the
ledger. The worktree stays; remove it with `bonsai remove`, never `herdr worktree remove`.
herdr 0.9.5 asks before closing a workspace's last pane from the TUI, but not from the CLI.
