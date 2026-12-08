---
name: codex-implement
description: Delegate implementation of an approved plan to OpenAI Codex via `codex exec` or the Codex TUI, then summarize the resulting diff. Use only when the user explicitly asks for Codex to implement; never invoke on your own initiative.
---

# codex-implement

Hand implementation work to Codex while Claude Code stays the planner/orchestrator.
See `~/dotfiles/docs/claude-codex.md` for the full workflow.

## When to use
- The user has asked, in this conversation, for Codex to implement a specific plan
  (Plan mode output, a plan file, or `$ARGUMENTS`).
- Otherwise implement in Claude Code. This skill is opt-in, never a default.

## Steps
1. Check that Codex is available:
   ```bash
   command -v codex
   ```
   If not found, stop and report: "Codex is not installed on this machine. Install via nix (`just build <host>`)."
   Do not switch to another tool unless the user asks.
2. Identify the task source, in this order: `$ARGUMENTS` → the approved plan file → the newest `.tmp/plan*.md`. If none exists, ask the user what to implement.
3. Make sure `.tmp/progress.md` reflects the current Goal/Plan (run the `handoff` skill first if it is stale).
4. Choose the delegation lane:

   **Lane A — Autonomous (background)**: Use when the full plan content can be embedded directly in the prompt and no interactive approval is needed. Read the plan file with Claude's Read tool first, then pass its content inline so Codex never needs to call MCP Read itself — that call fails in a no-TTY background process.
   ```bash
   codex exec -p shared -c approval_policy=never --json -o .tmp/codex-implement.jsonl \
     "<full plan content here>. Follow the standards in ~/.codex/AGENTS.md. Keep changes focused; do not commit."
   ```
   Run with `run_in_background`. Use `codex exec resume --last` to inspect a finished run.

   **Lane B — Supervised TUI**: Use when the task is complex, approval is needed, or Lane A keeps failing.

   Pick the environment with the same rule as `niwashi`: `HERDR_ENV=1` means herdr, otherwise a
   set `REX_BLOCK` means Rex. Then follow `~/.claude/skills/niwashi/references/<env>.md`, which
   holds the commands for each operation named below.

   1. Write the plan to `.tmp/codex-implement-brief.md`, ending with: "Follow ~/.codex/AGENTS.md.
      Keep changes focused. Do not commit."
   2. op `open` beside this pane, then op `start` an agent of kind `codex` named
      `codex-<slug>`, and wait with `status --registered`. On Rex, Codex has to report its
      status (see the kinds table there); if it never registers, stop and give the user the
      manual block below.
   3. op `send` one line: `Read .tmp/codex-implement-brief.md and implement it.`
   4. Run the status script with `--wait --timeout 1800` in the background. On `3`, tell the
      user which pane is waiting and what it asks (op `read`); the user answers there. Send an
      answer yourself (op `keys`) only when the user asks you to send a specific one. Never
      choose an approval yourself.
   5. When Codex settles, inspect `git diff` / `git status` yourself and update
      `.tmp/progress.md` with the `handoff` skill. Leave the pane open; close it (op `close`)
      only when the user says so.

   Outside herdr and Rex, present this exact block to the user as copy-paste for a
   **separate terminal pane**:

   ```
   別ペインで以下を実行してください:

   codex -p shared -a on-request
   ```

   Then ask the user to tell that Codex session to read `.tmp/codex-implement-brief.md`
   (written as in step 1). Do not rely on the custom slash commands in
   `~/.codex/prompts` (`/resume`, `/handoff`); give Codex the plan directly. When Codex goes
   idle, inspect `git diff` / `git status` yourself and update `.tmp/progress.md` via the
   `handoff` skill.

5. When Codex finishes, run `git diff` (and `git status`) and summarize what changed, file by file.
6. Update `.tmp/progress.md` (Done/Next/Open). Review the diff yourself; run `codex-review` only if the user asks for it.

## Notes
- **Lane A failure mode**: `codex exec` in background spawns `claude mcp serve` as a subprocess. Without a TTY, MCP tool calls (Read, Bash, Edit) are auto-cancelled with "user cancelled MCP tool call". Fix: embed all needed content in the prompt; do not ask Codex to read files via MCP.
- Orchestrating Codex from Claude still consumes Claude tokens. If Claude is near its limit, do not use this skill; tell the user to run `codex -p shared` directly and have it read `.tmp/progress.md`.
- Codex edits files itself; do not also edit them from Claude in parallel.
