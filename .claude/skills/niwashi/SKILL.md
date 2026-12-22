---
name: niwashi
description: Start the owners of a parallel run where the user can see them - one bonsai worktree and one agent per task, opened in herdr or Rex - then brief, supervise, and hand each branch back for verification and its own PR. The caller decides the split, the checks, and the PR shape - a pstack playbook through CLAUDE.md, or the user's request on a host without pstack. Use when the work splits into tasks that each land as their own PR, or when the user asks to run named tasks in parallel tabs. Requires running inside herdr (HERDR_ENV=1) or Rex (REX_BLOCK set).
---

# niwashi

Give each task of a parallel run a worktree and an agent the user can watch, and supervise them
from here. niwashi plays the part pstack's Claude Code adapter gives to `Agent` with
`isolation: "worktree"`: the caller decides what runs and how it is checked; niwashi decides
where it runs and how to reach it.

| Layer | Owner |
|---|---|
| what runs in parallel, how each branch is verified, the PR shape | the caller: a pstack playbook (`CLAUDE.md` → pstack), or the user's request on a host without pstack |
| worktree create / name / remove | bonsai |
| where agents run: open, start, send, read, keys, status, close | herdr or Rex, through `references/<env>.md` |
| issues and PRs | the `issue-driven` skill |
| list, brief, supervise, hand back, open PRs, ledger | this session |
| the work inside one task, with commits on its own branch | the task agent |
| approvals, conflicts, teardown, answers to a blocked agent | the user |

## Pick the environment

```bash
if [ "${HERDR_ENV:-}" = 1 ]; then ENV=herdr
elif [ -n "${REX_BLOCK:-}" ]; then ENV=rex
else echo "niwashi needs herdr or Rex" >&2; exit 1
fi
```

herdr running inside Rex sets both; herdr wins, because herdr is the one that sees each agent.
Rex sees only herdr's whole screen.

Read `references/$ENV.md` now. It maps the operations this file names (open, start, send,
read, keys, status, close) to commands, lists the agent kinds that environment can supervise,
and adds its own preflight. The tool's own CLI guide is the `herdr` skill or the `rex` skill.

## When to use
- The caller split the work into 2-4 tasks that each land as their own PR, with file scopes
  that do not overlap.
- Each task is worth a whole agent: a few minutes of work or more.

## When not to use
- Helpers whose result comes straight back to this session: a delegate, `arena`, `swarm`,
  `interrogate`, a verifier. They stay on `Agent`.
- Tasks touch the same files. Serialize them instead and say so.
- Neither herdr nor Rex. Stop; there is no other path.
- You are a niwashi child. Nesting is not allowed.

## 1. Preflight

Every check is a stop condition. Report the failure and stop; do not route around it.

```bash
command -v bonsai
git status --porcelain        # must print nothing
[ -f .bonsai.toml ]
git check-ignore -q .tmp/niwashi/brief.md
bonsai list
BASE=$(git branch --show-current); [ -n "$BASE" ]
PSTACK=no
if [ -n "${CLAUDE_CODE_PLUGIN_DIRS:-}" ] &&
  [ -f "$CLAUDE_CODE_PLUGIN_DIRS/skills/poteto-mode/SKILL.md" ]; then
  PSTACK=yes
fi
```

Then run the preflight in `references/$ENV.md`.

- Uncommitted work would not reach the worktrees, which branch from the base commit. Ask the
  user to commit or stash.
- Without `.bonsai.toml`, `bonsai list` still prints a table and only `bonsai add` fails. Ask
  before `bonsai init`: it writes `.bonsai.toml` and appends `.bonsai/` to `.gitignore`.
  `bonsai init --dry-run` writes too (bonsai 0.1.5), so do not use it to preview.
- An empty `$BASE` is a detached HEAD: there is no branch for the PRs to target.
- Task agents commit on their branches, so the brief and the report must never be tracked. If
  `.tmp/` is not ignored here, stop and ask the user to ignore it (globally or in this
  repository) before going on.
- `$PSTACK` only picks the default agent kind in step 2. The table shows the kind, so nothing
  switches without the user seeing it.

## 2. List the tasks and get approval

Copy the caller's split into this table, present it, and wait. Do not re-split the work here.

| task | issue | branch | file scope | agent |
|---|---|---|---|---|
| … | title draft | i<#>-<slug> | paths | poteto |

- agent: `poteto` when `$PSTACK` is `yes`, `claude` otherwise, unless the user names another
  kind for that row. `poteto` is Claude Code running pstack's poteto-mode inside the task; it
  starts as the `claude` kind and differs only in its brief and its launch line (step 5). Any
  other kind must be one `references/$ENV.md` lists. A `poteto` row with `$PSTACK` `no`, or a
  kind the environment does not list, stops the run: ask, and never substitute another agent.
- Run at most 3 at once unless the user agrees to more; each agent is a full session against a
  quota.

Approving the table approves two things: creating the issues, one per task plus a parent
tracking issue (the `issue-driven` skill owns everything issue- and PR-shaped); and creating
the worktrees and opening them. Task agents commit on their own branches without asking, as
AGENTS.md allows. Approving the table does not approve pushing or opening PRs.

The branch name is also the agent's name and its label in the environment: `i<issue#>-<slug>`,
within `[a-z][a-z0-9_-]{0,31}`. Issues come first, because the name needs the number.

## 3. Create the worktrees

For every row:

```bash
BRANCH=i123-docs-readme
bonsai add -c "$BRANCH" --base "$BASE"
WT=$(command bonsai cd "$BRANCH")
[ -d "$WT/.git" ] || [ -f "$WT/.git" ]
```

`command` is required: bonsai's shell integration defines `bonsai` as a function that runs
`builtin cd` for the `cd` subcommand instead of printing the path, so a bare `bonsai cd`
returns an empty string.

## 4. Open them and start the agents

Follow `references/$ENV.md`:

1. For each task: open its worktree, start the agent named `$BRANCH` with the approved kind
   (`claude` for a `poteto` row), then wait with `status --registered`.
2. Before any brief, every task agent must be idle: run `status --wait --timeout 60` on them.
   On exit 3, hand the prompt to the user as in step 6 and wait again after they answer.
   Never send a line to a blocked agent; it would be typed into the dialog, and its Enter
   would pick whichever option is selected.

Write the ledger (below) as soon as the locations exist.

## 5. Brief each agent

Write the brief into the task's worktree, then send one line:

```bash
mkdir -p "$WT/.tmp/niwashi"
# write "$WT/.tmp/niwashi/brief.md" from the template below
```

| kind | line |
|---|---|
| `poteto` | `/pstack:poteto-mode Read .tmp/niwashi/brief.md and follow it.` |
| any other | `Read .tmp/niwashi/brief.md and follow it.` |

The terminal carries only that line. A newline inside sent text reaches the agent's TUI as a
submit, and a long brief would arrive in pieces. The preflight confirmed that `.tmp/` is
ignored, so neither the brief nor the report gets committed.

A `poteto` line is a slash command, because pstack's rules load only from one. It runs the
playbook poteto-mode picks for the brief, and the brief's first line and its Rules section are
what keep that playbook inside the task.

Brief template. Lines marked `poteto only` go in only for that kind; drop the marker.

```markdown
Read <$CLAUDE_CODE_PLUGIN_DIRS>/skills/poteto-mode/worker.md before anything else.   (poteto only, with the absolute path)

# Brief: <task, one line>

- Branch: <branch>, already checked out in this worktree. Stay in it.
- Issue: #<n>
- Base: <BASE>

## Goal
<what to change and why>

## Scope
- In scope: <paths>
- Out of scope: everything else. Other agents own the rest of the repository.

## Shared boundary
<what this task must agree on with another one (a function's name and arguments, a type, a
config key), copied verbatim from the caller's split, or "none">

## Done when
<observable condition, e.g. `just test` passes>

## Tests to write first
<the test list for the tdd skill, or "none: no behavior change">

## From the contract
<the parts of `.tmp/<slug>-contract.md` this task needs (fixed approach, stop conditions),
copied verbatim, or "no contract">

## Background
<context the agent cannot get from the repository>

## Rules
- This brief overrides worker.md and the playbooks in so many words: do not run the Opening a
  PR playbook, do not open a pull request, do not push, and when a requirement is unclear, the
  approach would change, or the done condition would need to change, stop and write the
  question in the report instead of choosing.   (poteto only)
- Do not start niwashi: you are a niwashi child.
- Do not rename the session, tab, workspace, or pane you run in, whatever a session-start
  hook asks. The parent finds you by those labels.
- Commit on this branch as you go. Keep structural and behavioral changes in separate commits
  (tidy-first), with Angular prefixes. Do not push, merge, or open pull requests.
- Do not edit files outside the scope. If the task needs one, stop and say so in the report.
- When you finish, write `.tmp/niwashi/report.md` from the template below, then stop.

## Report template
# Report: <branch>
## Changed
## Commits
<`git log --oneline <BASE>..HEAD`>
## Verified
<commands you ran and their results>
## Concerns
<what the parent should check, or "none">
```

The contract lives in the caller's `.tmp/`, which no worktree can see; copying the needed part
into the brief is the only way it reaches the agent.

## 6. Supervise in the background

Start the wait with Bash `run_in_background`, task agents only:

```bash
STATUS=~/.claude/skills/niwashi/scripts/$ENV-status.sh
"$STATUS" --wait --timeout 1800 <env args from references> i123-docs-readme i124-fix-lint
```

You are notified when it exits. Until then, keep talking with the user as usual. Act on the
exit code, then start the wait again unless everyone has settled:

- `0`: everyone settled. Hand back.
- `3`: someone needs a human (blocked, or error on Rex). Read that agent's screen (op `read`)
  and tell the user where it is (the location from the ledger) and what it asks. The user
  answers there directly. Send an answer yourself (op `keys` or `send`) only when the user asks
  you to send a specific one. Never choose an approval option yourself.
- `2`: 30 minutes without anyone settling. Send one message naming who is still working, then
  wait again.
- `1`: the script or the environment failed. Report the output and stop.

## 7. Hand back

Per task, in ledger order:

```bash
cat "$WT/.tmp/niwashi/report.md"
git -C "$WT" status --porcelain          # leftovers: ask the agent why
git -C "$WT" log --oneline "$BASE"..HEAD
git -C "$WT" diff --stat "$BASE"...HEAD
```

Then verify the branch the way the caller says:

- From a pstack playbook: its verification (`CLAUDE.md` → pstack). Verifiers that wrote none of
  the code re-run the brief's done condition, audit the diff and the commit split, and return
  VERIFIED, NOT VERIFIED, or INCONCLUSIVE. Only a VERIFIED branch goes on to step 9.
- From the user's request on a host without pstack: run the repository's checks inside the
  worktree, read the diff, and check that no commit mixes a structural change with a behavioral
  one (AGENTS.md Hard Rules).

Report per task: what changed, what the checks showed, what the agent flagged.

## 8. Rework or abandon

- Rework: append a `## Rework <n>` section to the end of the brief, saying what to fix and the
  done condition, then send:
  ```
  Read .tmp/niwashi/brief.md again, follow its last Rework section, and rewrite .tmp/niwashi/report.md.
  ```
  Go back to step 6. How many rounds to allow is the caller's call.
- Abandon: say so and leave everything standing. Teardown still needs its own yes.

If `status` says `missing`, the agent exited and its name went with it. Start it again in the
same location (op `start`, then `status --registered`). It has lost its conversation, which is
why the brief lives in a file: send the same line as in step 5.

## 9. Open the PRs

One PR per task, as the `issue-driven` skill says: based on `$BASE`, with `Closes #N`. Stack a
PR on another task's branch only when it builds on that branch.

Before asking, list the branch's commits and the checks left to CI (AGENTS.md Hard Rules). Push
and open the PR in one command, so a single approval prompt shows both:

```bash
git -C "$WT" push -u origin "$BRANCH" &&
  (cd "$WT" && gh pr create --base "$BASE" --title "<type(scope): subject>" --body-file <body>)
```

Then stop and hand the PRs to the user; the user merges. After one merges, a remaining branch
may need a rebase onto the new base and a re-run of its checks before its next push, which needs
its own approval.

## 10. Tear down only when the user says so

Nothing is closed or removed until the user says so in the message just before it. Approval to
push or open a PR is not approval to tear down, and approval for one branch is not approval
for the next. For PR-landed branches the trigger is the `issue-driven` skill's: the user merges,
you verify `MERGED`, then you propose cleanup with its exact scope.

When the work settles, report the state and print the commands from `references/$ENV.md`
(op `close`) plus `bonsai remove <branch>`. Do not run them. If the user says yes, repeat the
scope back first, then run only what they named. bonsai owns the worktrees; never remove one
through herdr or Rex. A merged branch whose worktree still stands is a normal end state.

## Ledger

Write `.tmp/niwashi/ledger.md` in this checkout when the worktrees are created, and update it
after briefing, hand-back, each PR, and any teardown:

```
| task | issue | pr | branch | worktree | env | location | agent | status | reworks | teardown |
```

`teardown` records what was actually run: never write `closed` for something left standing.
After an interruption, rebuild state from this file, the environment's own listing
(`references/$ENV.md`), and `gh issue view` / `gh pr view`, never from ids or numbers
remembered earlier in the session.

## Notes

- Child agents load the shared `AGENTS.md` themselves, so TDD and tidy-first already apply.
- Children never run this skill. A `poteto` child may still start `Agent` subagents inside its
  own task; those are its helpers, not niwashi children.
- A worktree is a separate checkout. Only what you write into its `.tmp/niwashi/` reaches the
  agent.
- The first agent started in a fresh worktree asks the user to trust the folder. It shows up
  as blocked (on herdr, `agent start` also fails with `agent_not_ready`); hand it to the user
  like any prompt. The idle check in step 4 keeps the brief from landing in that dialog.
