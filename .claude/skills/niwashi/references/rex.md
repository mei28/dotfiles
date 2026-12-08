# niwashi on Rex

The operations SKILL.md names, written for Rex 0.1.0-preview.25. Rex's own CLI guide is the
`rex` skill (it prints `rex __internal skill`); read it before the first control command.
`codex-implement` uses the same operations for its supervised lane.

## Preflight

```bash
[ -n "${REX_BLOCK:-}" ] && [ "${HERDR_ENV:-}" != 1 ]
command -v rex        # .bashrc puts $REX_BIN_DIR on PATH inside Rex; open a new shell if not
rex whoami --json
```

## Agent kinds

Rex learns an agent's status only when the agent reports it with OSC 7501. These kinds do:

| kind | command | reports as |
|---|---|---|
| claude | `claude` | `claude-code` |
| codex | `codex` | `codex` (confirmed with codex-cli 0.171.0) |

Any other kind (opencode, agy, pi, ...): stop and tell the user to run this batch inside herdr.
To add a kind, give it a status reporter (for example an opencode plugin that writes OSC 7501),
confirm it in a live run, and add a row here.

## Names and layout

Pass `-s "$SESSION"` to every command that takes a block (`send`, `send-key`, `capture`,
`block call`, `block rename`). Without it, rex looks for the block only in the caller's own
session and fails with `block target not found`, even given a full block id.

One Rex session per niwashi run, labeled `niwashi-<slug>`. One tab (window) per worktree,
labeled with the branch, and the terminal block in that tab carries the same label.
`rex-status.sh` finds an agent by that block label, so labels must be unique within the session.

Rex does not switch the app to a session created from the CLI. Tell the user the session and
tab names; they open it from the session list.

## open: the run's session, with the integration worktree as its first tab

```bash
SESSION="niwashi-$SLUG"
if rex ls | awk 'NR > 1 { print $1 }' | grep -qx "$SESSION"; then
  echo "Rex session $SESSION already exists" >&2; exit 1
fi
rex new "$SESSION" -c "$INTEG" --window "integ-$SLUG"
INTEG_BLOCK=$(rex block ls -s "$SESSION" -q --short=false)
rex block rename "$INTEG_BLOCK" "integ-$SLUG" -s "$SESSION"
```

The integration tab runs a plain shell.

## open: a task worktree

```bash
BLOCK=$(rex window new -s "$SESSION" "$BRANCH" -c "$WT" --focus=false --json |
  python3 -c 'import sys,json; print(json.load(sys.stdin)["block_ids"][0])')
rex block rename "$BLOCK" "$BRANCH" -s "$SESSION"
```

Location for the ledger: `$SESSION` and the full block id `$BLOCK`. Block ids stay the same
when a tab moves.

## open: beside the calling pane (codex-implement)

```bash
SESSION=$(rex whoami --json | python3 -c 'import sys,json; print(json.load(sys.stdin)["session_id"])')
BLOCK=$(rex split -b "$REX_BLOCK" --split=right -c "$PWD" --label "$NAME" --focus=false --json |
  python3 -c 'import sys,json; print(json.load(sys.stdin)["block_ids"][0])')
```

Check that no other block in the session already has the label `$NAME`.

## start

```bash
rex send -s "$SESSION" -b "$BLOCK" "$COMMAND" && rex send-key -s "$SESSION" -b "$BLOCK" enter    # COMMAND from the kinds table
~/.claude/skills/niwashi/scripts/rex-status.sh --registered --session "$SESSION" "$NAME"
```

The agent runs inside the tab's shell, so the tab survives Ctrl-Z or the agent exiting.

Before the first brief, the agent has to be idle:

```bash
~/.claude/skills/niwashi/scripts/rex-status.sh --wait --timeout 60 --session "$SESSION" "$NAME"
```

Claude Code in a fresh worktree first asks whether to trust the folder, with "No, exit"
preselected. It reports that as `blocked` (kind `permission`, message "trust this folder"),
so `--registered` succeeds and `--wait` exits 3. Hand the prompt to the user and wait again.
Never send a line while the agent is blocked: `rex send` types into the dialog, and the Enter
after it picks the selected option, which here exits the agent.

## send: one line

```bash
rex send -s "$SESSION" -b "$BLOCK" "Read .tmp/niwashi/brief.md and follow it." &&
  rex send-key -s "$SESSION" -b "$BLOCK" enter
```

`rex send` types the text into whatever runs in the block, even an approval dialog. Check
`status` first and do not send to a blocked agent.

## read

```bash
rex capture -s "$SESSION" -b "$BLOCK" --trim --unwrap | tail -n 120
```

## keys: relay an answer the user asked you to send

```bash
rex send-key -s "$SESSION" -b "$BLOCK" <key>...     # e.g. enter, escape, down
```

## status

```bash
~/.claude/skills/niwashi/scripts/rex-status.sh [--registered|--wait] [--timeout SECONDS] \
  --session "$SESSION" <name>...
```

An agent whose status is `error` counts as needing a human, the same as `blocked`. Exit codes
are in SKILL.md step 6.

## Listing for recovery

```bash
rex ls
rex block ls -s "$SESSION" --json --short=false
```

## close (only when the user says so)

```bash
rex window close -s "$SESSION" "$BRANCH"     # one task's tab
rex kill "$SESSION"                          # the run's session, once every tab is done
```

Closing ends the programs running there. The worktree stays; remove it with `bonsai remove`.
