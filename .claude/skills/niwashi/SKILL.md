---
name: niwashi
description: Run independent tasks in parallel - one bonsai worktree and one agent per task, opened in herdr or Rex, plus an integration worktree where this session merges accepted branches and runs the tests before anything lands. This session decomposes, briefs, supervises, harvests, and integrates. Use when a request splits into tasks that touch disjoint files and should progress at the same time. Requires running inside herdr (HERDR_ENV=1) or Rex (REX_BLOCK set).
---

# niwashi

Split a request into independent tasks, give each task a worktree and an agent, and supervise
them from here. Accepted branches meet in an integration worktree first; the base branch moves
only when the user says how.

| Layer | Owner |
|---|---|
| worktree create / name / remove | bonsai |
| where agents run: open, start, send, read, keys, status, close | herdr or Rex, through `references/<env>.md` |
| decompose, brief, supervise, harvest, integrate, land | this session |
| the work inside one task, with commits on its own branch | the task agent |
| accepting, conflicts, landing, teardown, answers to a blocked agent | the user |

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
- One request splits into 2-4 tasks whose file scopes do not overlap.
- Each task is worth a whole agent: a few minutes of work or more.

## When not to use
- Tasks touch the same files. Serialize them instead and say so.
- Neither herdr nor Rex. Stop; there is no other path.
- You are a niwashi child (task or integration agent). Nesting is not allowed.

## 1. Preflight

Every check is a stop condition. Report the failure and stop; do not route around it.

```bash
command -v bonsai
git status --porcelain        # must print nothing
[ -f .bonsai.toml ]
git check-ignore -q .tmp/niwashi/brief.md
bonsai list
BASE=$(git branch --show-current); [ -n "$BASE" ]
```

Then run the preflight in `references/$ENV.md`.

- Uncommitted work would not reach the worktrees, which branch from the base commit. Ask the
  user to commit or stash.
- Without `.bonsai.toml`, `bonsai list` still prints a table and only `bonsai add` fails. Ask
  before `bonsai init`: it writes `.bonsai.toml` and appends `.bonsai/` to `.gitignore`.
  `bonsai init --dry-run` writes too (bonsai 0.1.5), so do not use it to preview.
- An empty `$BASE` is a detached HEAD: there is no branch to land on.
- Task agents commit on their branches, so the brief and the report must never be tracked. If
  `.tmp/` is not ignored here, stop and ask the user to ignore it (globally or in this
  repository) before going on.

## 2. Decompose and get approval

Split the request into tasks with disjoint file scopes. Run at most 3 at once unless the user
agrees to more; each agent is a full session against a quota. Present this table and wait:

| task | issue | branch | file scope | shared boundary | agent | review |
|---|---|---|---|---|---|---|
| … | title draft | i<#>-<slug> | paths | types, signatures, config keys shared with another task, or none | claude | no |

- shared boundary: whatever two tasks must agree on - a function's name and arguments, a type,
  a config key. Disjoint files do not prevent a mismatch here. Each brief copies its row
  verbatim. When the boundary is too large to settle in words, propose a first task that only
  adds it, and start the rest after it is merged into the integration branch.
- agent: `claude` unless the user names another kind for that row. It must be a kind
  `references/$ENV.md` lists. Otherwise stop and ask; never substitute another agent.
- review: `no` by default. Propose `yes` for large or risky tasks; harvest then runs
  `/code-review` on that branch.
- Integration line: branch `integ-<slug>`, worktree `.bonsai/integ-<slug>`, no agent. It is
  part of the same approval.

Approving the table approves two things: creating the issues, one per task plus a parent
tracking issue (the `issue-driven` skill owns everything issue- and PR-shaped); and creating
the worktrees and opening them. Task agents commit on their own branches without asking, as
AGENTS.md allows. Approving the table does not approve merging into the integration branch,
pushing, or opening PRs.

The branch name is also the agent's name and its label in the environment: `i<issue#>-<slug>`,
within `[a-z][a-z0-9_-]{0,31}`. Issues come first, because the name needs the number.

## 3. Create the worktrees

For every row, then the integration line:

```bash
BRANCH=i123-docs-readme          # or integ-<slug>
bonsai add -c "$BRANCH" --base "$BASE"
WT=$(command bonsai cd "$BRANCH")
[ -d "$WT/.git" ] || [ -f "$WT/.git" ]
```

`command` is required: bonsai's shell integration defines `bonsai` as a function that runs
`builtin cd` for the `cd` subcommand instead of printing the path, so a bare `bonsai cd`
returns an empty string.

## 4. Open them and start the agents

Follow `references/$ENV.md`:

1. Open the integration worktree. It gets a plain shell and no agent; the user can look around
   in it, and you merge into it from here.
2. For each task: open its worktree, start the agent named `$BRANCH` with the approved kind,
   then wait with `status --registered`.
3. Before any brief, every task agent must be idle: run `status --wait --timeout 60` on them.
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

```
Read .tmp/niwashi/brief.md and follow it.
```

The terminal carries only that line. A newline inside sent text reaches the agent's TUI as a
submit, and a long brief would arrive in pieces. The preflight confirmed that `.tmp/` is
ignored, so neither the brief nor the report gets committed.

Brief template:

```markdown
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
<the row from the approved table, verbatim, or "none">

## Done when
<observable condition, e.g. `just test` passes>

## Tests to write first
<the test list for the tdd skill, or "none: no behavior change">

## Background
<context the agent cannot get from the repository>

## Rules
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

## 6. Supervise in the background

Start the wait with Bash `run_in_background`, task agents only:

```bash
STATUS=~/.claude/skills/niwashi/scripts/$ENV-status.sh
"$STATUS" --wait --timeout 1800 <env args from references> i123-docs-readme i124-fix-lint
```

You are notified when it exits. Until then, keep talking with the user as usual. Act on the
exit code, then start the wait again unless everyone has settled:

- `0`: everyone settled. Harvest.
- `3`: someone needs a human (blocked, or error on Rex). Read that agent's screen (op `read`)
  and tell the user where it is (the location from the ledger) and what it asks. The user
  answers there directly. Send an answer yourself (op `keys` or `send`) only when the user asks
  you to send a specific one. Never choose an approval option yourself.
- `2`: 30 minutes without anyone settling. Send one message naming who is still working, then
  wait again.
- `1`: the script or the environment failed. Report the output and stop.

## 7. Harvest

Per task, in ledger order:

```bash
cat "$WT/.tmp/niwashi/report.md"
git -C "$WT" status --porcelain          # leftovers: ask the agent why
git -C "$WT" log --oneline "$BASE"..HEAD
git -C "$WT" diff --stat "$BASE"...HEAD
```

- Run the repository's test command inside the worktree.
- Read the diff; a settled agent is not a correct agent.
- Check the commit split: no commit mixes a structural change with a behavioral one.
- If the row says `review: yes`, run `/code-review` with the branch as its target.

Report per task: what changed, what passed, what the agent flagged.

## 8. Accept, rework, or abandon

Decide per task.

- Accept: step 9.
- Abandon: say so and leave everything standing. Teardown still needs its own yes.
- Rework: append a `## Rework <n>` section to the end of the brief, saying what to fix and the
  done condition, then send:
  ```
  Read .tmp/niwashi/brief.md again, follow its last Rework section, and rewrite .tmp/niwashi/report.md.
  ```
  Go back to step 6.

You may send rework twice per task on your own judgment; a branch taken back out of the
integration branch (step 9) counts too. For a third, stop and show the user the report and the
diff summary. The user picks: continue, rewrite the brief, or abandon.

If `status` says `missing`, the agent exited and its name went with it. Start it again in the
same location (op `start`, then `status --registered`). It has lost its conversation, which is
why the brief lives in a file: send the same one line.

## 9. Integrate

You run the merges and the tests yourself, in the integration worktree, one branch at a time
in ledger order. That is how you know which branch broke the build: two branches that pass
alone can still break together.

```bash
INTEG=$(command bonsai cd "integ-$SLUG")
[ -d "$INTEG/.git" ] || [ -f "$INTEG/.git" ]
```

Per accepted task:

1. Ask the user once to merge `<branch>` into `integ-<slug>`.
2. Merge and test:
   ```bash
   git -C "$INTEG" merge --no-ff "$BRANCH"
   # then run the test command inside "$INTEG"
   ```
3. Branch on the outcome.

Passed: next task.

Conflict: `git -C "$INTEG" merge --abort`, then ask the user which way to go. Do not resolve it
yourself.
- Send back (default): rework the task (step 8) with "merge integ-<slug> into this branch and
  resolve the conflicts in <files>".
- Resolve in the integration worktree: with the user's yes, start an agent in the integration
  location (op `start`), write `$INTEG/.tmp/niwashi/brief.md` asking it to redo the merge and
  resolve <files>, and send the one line. That yes also covers its commits on `integ-<slug>`.
  Read `git -C "$INTEG" log` and the diff before the next merge.

Tests fail, bug inside the branch: undo the merge right away, before any other merge, so
`HEAD~1` is the state before it. Then rework the task.
```bash
git -C "$INTEG" reset --hard HEAD~1
```

Tests fail, interaction between branches: the fix belongs to no task branch. Ask the user
whether to start an agent in the integration location for it, as for a conflict. Its commits
on `integ-<slug>` are covered by that yes; read them before going on.

## 10. Land

When every accepted task is in and the tests pass in the integration worktree, report and stop:

```bash
git -C "$INTEG" diff --stat "$BASE...integ-$SLUG"
git -C "$INTEG" log --format=%s "$BASE..integ-$SLUG"
```

Give the user the diff stat, the test result, and any commits made in the integration
worktree. Then ask how to land. The default is one pull request from `integ-<slug>` whose body
has `Closes #N` for every child issue (`issue-driven` skill). Pushing and opening the PR each
need their own approval.

Merge method for that PR: if the commit subjects include both `refactor` and any of `feat`,
`fix`, or `perf`, use a merge commit so the split survives on the base branch. Otherwise
squash.

A local merge into `$BASE` is the other shape the user may ask for. Nothing then closes the
issues on GitHub; close them right after and say so.

## 11. Tear down only when the user says so

Nothing is closed or removed until the user says so in the message just before it. Approval to
merge, push, or land is not approval to tear down, and approval for one branch is not approval
for the next. For PR-landed branches the trigger is the `issue-driven` skill's: the user merges,
you verify `MERGED`, then you propose cleanup with its exact scope.

When the work settles, report the state and print the commands from `references/$ENV.md`
(op `close`) plus `bonsai remove <branch>`. Do not run them. If the user says yes, repeat the
scope back first, then run only what they named. bonsai owns the worktrees; never remove one
through herdr or Rex. A merged branch whose worktree still stands is a normal end state.

## Ledger

Write `.tmp/niwashi/ledger.md` in this checkout when the worktrees are created, and update it
after briefing, harvest, each merge, and any teardown:

```
| task | issue | pr | branch | worktree | env | location | agent | status | reworks | teardown |
```

The integration worktree gets a row with `integration` in the task column. `teardown` records
what was actually run: never write `closed` for something left standing. After an interruption,
rebuild state from this file, the environment's own listing (`references/$ENV.md`), and
`gh issue view` / `gh pr view`, never from ids or numbers remembered earlier in the session.

## Notes

- Child agents load the shared `AGENTS.md` themselves, so TDD and tidy-first already apply.
- Children never run this skill. The integration agent, when there is one, is a child too.
- A worktree is a separate checkout. Only what you write into its `.tmp/niwashi/` reaches the
  agent.
- The first agent started in a fresh worktree asks the user to trust the folder. It shows up
  as blocked (on herdr, `agent start` also fails with `agent_not_ready`); hand it to the user
  like any prompt. The idle check in step 4 keeps the brief from landing in that dialog.
