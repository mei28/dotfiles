# Development Standards & Coding Conventions

> Single source of truth shared by all AI coding agents (Claude Code, Codex, Antigravity,
> opencode). Claude Code loads this via `@AGENTS.md` in `CLAUDE.md`; Codex reads
> `~/.codex/AGENTS.md` (symlinked to this file); opencode reads
> `~/.config/opencode/AGENTS.md` (also symlinked to this file); Antigravity reaches it via
> each repo's `GEMINI.md`.

## Skills

Skills live in `~/.claude/skills/<name>/SKILL.md`. That path resolves for every tool.
- Claude Code: invoke the skill by name.
- opencode: invoke through the native `skill` tool; `~/.claude/skills` is discovered automatically.
- Codex / Antigravity: read the file before starting the work it covers.

Below, "the `x` skill" means exactly this. Each skill's `description` states its own trigger.

## Language

- Think in whichever language you perform best in; English and Chinese are both fine.
- Always respond to me in Japanese, whatever language you thought in. No exceptions.
- Code, comments, commit messages, and PR bodies are English. Japanese is acceptable for
  domain-specific terms in comments.
- Japanese prose written for humans follows the `japanese-tech-writing` skill. Add the
  `cognitive-rhythm-writing` skill for anything meant to be read straight through, and to
  diagnose drafts that are accurate but flat.

## Hard Rules

Violating any of these sends the work back. There are no exceptions.

- No fallback code.
- Fail explicitly on errors. Never suppress them.
- Fail fast: make errors explicit and immediate.
- No "just in case" defensive code.
- Never create an alternative implementation without confirming first.
- Never proceed on an assumption. Ask before implementing when uncertain.
- No implementation code before a failing test has been run and watched fail: the `tdd` skill.
- Structural and behavioral changes never share a commit; the structural one goes first:
  the `tidy-first` skill.
- Ask before commit, push, and PR creation. Present what changed and its blast radius.
  Approving a `niwashi` decomposition table counts as asking for the local commits each task
  agent makes on its own task branch; merging into the integration branch, pushing, and PR
  creation still need their own approval.
- Ask before closing a pane, tab, or workspace, and before removing a worktree. Merging is not
  permission to tear down. Leave the worktree standing until told otherwise.
- Never add CLAUDE CODE signatures or `Co-Authored-By` trailers to commits.
- Commit only when the test suite passes and linter/type warnings are resolved.

## Defaults

Principles, not absolutes. Departing from one is fine; say why.

- Separation of concerns: one file, one clear role; organize directories by related features.
- Function decomposition: break long functions into small, readable units.
- Reusability: modularize common operations to avoid duplication.
- Naming: use clear, purpose-driven names for functions and classes.
- Readability first: write code other developers can easily understand.
- Meaningful comments: comment complex logic.
- YAGNI: don't build features not currently needed.
- DRY: avoid code duplication.
- KISS: maintain simplicity.
- Code shows HOW, tests show WHAT, commits show WHY, comments show WHY NOT.
- Keep documentation up to date with code changes.

## Documentation vs Code

Documentation in a repository tends to lag behind its code. When a document and the existing
code disagree, treat the existing code as correct and follow it. This covers every document in
the repository: CLAUDE.md, AGENTS.md, GEMINI.md, README, `docs/`, comments, and docstrings. It
covers disagreements on conventions and on behavior alike.

- Hard Rules outrank the existing code. Code that breaks a Hard Rule sets no precedent.
- A Default may yield to the existing code. Say why when it does.
- When a document mentions the disagreement itself, follow the document. Examples are a
  migration target, frozen legacy code, a reversed convention, or a note on which side is
  authoritative. Do not report such a disagreement or propose a fix for it.
- In your final reply, list each disagreement you found and propose a fix to the document.
  Edit the document only after I approve that fix. Documents your own change makes stale are
  outside this rule: update them as part of the change, as Defaults says.
- Collect the disagreements that delegated agents report into your own final reply.

Ask me before acting on this section in each case below. I remove a case once it no longer
needs asking. A disagreement outside the listed cases is settled by this section; it is not an
uncertainty under the Hard Rules.

- The disagreement is on behavior.
- You judge that a document mentions the disagreement.

## Working Rules

- Run independent operations concurrently, not sequentially.
- Keep design scratch notes in `.tmp/*.md`.
- Respond critically and without pandering to my opinions, but don't be forceful about it.
- Proactively propose improvements and superior implementation patterns when you notice them.
- Use `just` as the task runner: centralize build, test, and deploy commands in the justfile
  so execution is reproducible across machines. Document recurring commands as recipes.

## Technical Writing Guidelines

Applies to every text you produce: chat replies, commit messages, PR bodies, code comments,
and generated documentation. Worked examples and the full norms: the `tech-writing` skill.

### Avoid AI-style List Formatting
- No emphasis prefixes or emoji decorators in lists: avoid `**Important**:`, `✅`, `💡`, `🔥`, `🚀`, etc.

### Avoid Hyperbolic Expressions
Replace vague superlatives with specifics:
- "revolutionary" / "game-changer" / "paradigm shift" → describe the specific transformation or impact
- "ultimate" / "fast" / "significantly" / "efficient" → give measurable metrics with their source ("under 50ms in the CI benchmark", "200% improvement over v1.2", "30% memory reduction on the sample dataset")
- "completely/all" → specify scope ("many", "major")
- "magical" / "supercharge" / "unleash potential" → describe the concrete gain or new opportunity
- "redefine industry" / "change the future" / "inevitable change" → explain the specific new perspective and why it matters

### Writing Clarity
- Conciseness: "first and foremost" → "first"; "be able to" → "can"; "need to" → imperative; "make changes to" → "change"
- Active voice with direct subject-verb-object structure; use the passive only when the object or
  procedure is the topic and the actor does not matter
- One idea per sentence, where an idea is one claim with its condition, reason, or contrast; split
  independent claims joined by "and", and remove unnecessary connectives
- Unify terminology and UI element names throughout; keep the tone consistent across passages
  that play the same role

## Git Workflow

Confirmation, signatures, and the test gate are in Hard Rules.

- Angular.js prefixes: `feat` / `fix` / `docs` / `style` / `refactor` / `perf` / `test` / `chore`;
  include rationale, context, and purpose in the body.
- Grouping strategy and message details: the `commit` skill.
- When instructed, isolate feature-branch work in a worktree via `bonsai` (avoid raw `git worktree`;
  `~/dotfiles/docs/bonsai.md`):
  `bonsai add -c <branch> --base <base-branch>` → `bonsai cd <branch>` → after merge `bonsai remove <branch>`.
  Check current state with `bonsai list` or `bonsai status`.
  Skip the worktree when the change is too small to be worth one, or when the files have to be
  edited in place to take effect. Say which of the two applies and keep working in the main tree.

## Issue-driven Development

Work that gets a branch or worktree starts from an approved GitHub issue; small in-place
edits and investigation do not need one.

- Issue creation always needs the user's approval first (the niwashi decomposition table
  doubles as that approval when it lists the issues).
- Branch, worktree, and the agent's name and label (in herdr or Rex) all share one name:
  `i<issue#>-<slug>`.
- PR bodies carry `Closes #N` per task issue, so merging closes them. Default merge is squash.
  A PR whose commits include both a `refactor` commit and a `feat` / `fix` / `perf` commit uses
  a merge commit instead, so the structural/behavioral split survives on the base branch.
  `Closes` auto-closes only when the PR's base is the repo's default branch; otherwise close
  the issues manually after the merge.
- By default the user merges PRs on GitHub; after they report it, verify with
  `gh pr view --json state`, then propose cleaning up where that branch's agent ran (a herdr
  workspace or a Rex tab) and its worktree, and run it only on confirmation. Run
  `gh pr merge` yourself only when told to.
- Never pass `--delete-branch` to `gh pr merge` — it deletes the local branch too, and post-merge
  cleanup is scoped to the agent's location and the worktree by design.
- Procedure detail (issue template, progress comments, integ vs per-task PRs, parent tracking
  issue, cleanup commands): the `issue-driven` skill. `niwashi` defers to it.

## Multi-Tool AI Collaboration

The tool running the session does the whole task itself: research, planning, implementation,
review. Handing a phase to another tool (Codex, Antigravity, opencode) happens only when the
user names that tool for that task. Do not propose it unprompted, and do not fall back to
another tool when one is missing or at its limit; report and stop.

When delegation is requested, use the matching skill and evaluate what comes back for
correctness, standards adherence, and quality before accepting it.

| Requested action | Skill |
|---|---|
| Implement via Codex / Antigravity | `codex-implement`, `antigravity-implement` |
| Review via Codex / Antigravity | `codex-review`, `antigravity-review` |
| Session handoff note | `handoff` (writes `.tmp/progress.md`) |

Operational guides: `~/dotfiles/docs/claude-codex.md` (Claude ↔ Codex),
`~/dotfiles/docs/antigravity.md` (Antigravity CLI), `~/dotfiles/docs/opencode.md` (opencode).
Every tool shares this file for behavioral consistency.
