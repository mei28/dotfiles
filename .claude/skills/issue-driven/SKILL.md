---
name: issue-driven
description: "Start branch/worktree work from an approved GitHub issue, keep progress visible in the issue thread, land via a PR whose Closes #N auto-closes the issue (squash by default), and clean up the workspace/worktree after the merge on confirmation. Use when a task gets its own branch — solo or in a niwashi batch — or when the user says issue駆動, issue を建てて, 起票して."
---

# issue-driven

The what and why (approval gates, naming, merge defaults, cleanup scope) are pinned in
`AGENTS.md` → Issue-driven Development. This skill is the how. `niwashi` defers to this
skill for everything issue/PR-shaped.

## Requires

`gh` authenticated and the working repo on GitHub: `gh repo view --json name`. If that fails,
stop and ask whether to proceed issue-less. Never skip the issue silently — the issue is the
user's visibility into what is running.

## 1. Approve, then create issues

Issue creation always needs the user's approval first.

- Solo task: present a 1-2 line draft (title + body) and wait for a yes, then create.
- niwashi batch: the task list niwashi shows before any agent starts has an `issue` column;
  approving it approves creating all of them, plus one parent tracking issue (§4).

Create with `gh issue create` and parse the number from the returned URL:

```bash
URL=$(gh issue create --title "<title>" --body "<body>")
NUM=${URL##*/}
```

Body template, kept short:

```
## Goal
<one line>
## 背景 / Context
<one or two lines>
## Done when
<observable condition, e.g. `just test` passes / PR merged>
```

## 2. Name everything after the issue

branch, worktree, and the agent's name and label (in herdr or Rex) all take
`i<issue#>-<slug>` — e.g. `i123-fix-lint`. `bonsai list` and the environment's own listing then
point straight at the issue.

Agent names must match `[a-z][a-z0-9_-]{0,31}`, so keep slugs short. Collisions are handled per
environment in `niwashi`'s `references/<env>.md`.

Ordering is fixed: create issues first, then branches/worktrees. The name needs the number.

## 3. Progress comments

The supervising session posts; child agents never run `gh`. Post one short comment per
transition — briefed / settled / accepted / PR opened / merged — so the issue thread reads as
a timeline without anyone watching the panes:

```bash
gh issue comment "$NUM" -R ":owner/:repo" --body "settled: <one-line outcome>"
```

In a niwashi worktree the remote path is unchanged, so plain `gh issue comment` resolves
`:owner/:repo` from the worktree's origin.

## 4. Batches: one parent tracking issue

For a niwashi batch, create one parent issue whose body is a task list of the children:

```
- [ ] #123
- [ ] #124
```

GitHub checks each item as that child issue closes, so the parent is a live status board.
Close the parent manually once the batch has landed and cleanup is confirmed.

## 5. Land via PR, one per task

Each task branch gets its own PR with `Closes #123`, based on the branch the work started from
(normally the default branch), as in pstack's Autopilot-stack. Stack a PR on another task's
branch only when it builds on that branch; its issue then closes manually (below). After one PR
merges, rebase a remaining branch onto the new base and re-run its checks before its next push.

- Pushing, PR creation, and merge each need their own approval (AGENTS.md Hard Rules). Pushing
  and opening a PR in one command puts both in a single approval prompt.
- Default merge: `gh pr merge --squash`, run only when the user tells you to. Otherwise the
  user merges on GitHub and reports it; verify with `gh pr view "$PR" --json state -q .state`
  == MERGED before proposing cleanup.
- Exception to squash: when the PR's commits include both a `refactor` commit and a `feat`,
  `fix`, or `perf` commit, merge with a merge commit (`gh pr merge --merge`, or GitHub's
  "Create a merge commit") so the structural/behavioral split survives on the base branch.
  Check with `gh pr view "$PR" --json commits -q '.commits[].messageHeadline'`. Say which
  method applies when you hand the PR over.
- `Closes` auto-closes only when the PR's base is the repo's default branch. For any other
  base, close the issues manually right after the merge and say you did.
- Never pass `--delete-branch`: it deletes the local branch too, and cleanup is scoped to
  workspace + worktree by design. Remote branch buildup is the repo's
  "Automatically delete head branches" setting's job, not this command's.

## 6. After merge: cleanup (confirm every time)

The merge never implies teardown. Verify MERGED, show the exact scope, get a yes, then run
only what was named:

```bash
# close the agent's location: op `close` in niwashi's references/<env>.md
bonsai remove "$BRANCH"
```

herdr or Rex owns where the agent ran; bonsai owns the worktree, so remove worktrees only with
`bonsai remove`. Local branches stay: a squash merge breaks ancestry, so deleting them takes
`git branch -D`, which is a separate explicit request.

## 7. Ledger and recovery

niwashi's ledger (`.tmp/niwashi/ledger.md`) has `issue` and `pr` columns. After an
interruption, rebuild from the ledger plus the environment's own listing, and reconcile the
issue/pr columns with
`gh issue view` / `gh pr view` — never from ids or issue numbers remembered in-session.
