@AGENTS.md

# Claude Code Specific

The shared development standards live in `AGENTS.md` (imported above and also read by Codex,
Antigravity, and opencode). Only Claude-Code-specific rules belong here.

## Planning & Subagents
- Use Plan mode for non-trivial tasks. Explore the codebase with the Explore subagent and design with the Plan subagent before implementing.
  Inside a `/pstack:poteto-mode` run this does not apply: the contract from grill-me and the
  playbook's own design steps take its place.
- Implement in Claude Code as well. Codex / Antigravity come in only when the user asks for them;
  see the Multi-Tool AI Collaboration section in `AGENTS.md`.

## pstack
- When a pstack skill and `AGENTS.md` disagree, follow `AGENTS.md` and name the disagreement in
  your reply. Known ones: the Worktree cleanup playbook removes worktrees without asking;
  `no-comments` and `comment-sicko` strip the comments the Defaults ask for; Opening a PR works
  from a raw `git worktree` instead of `bonsai`; Autopilot-full lets owners push and merge
  without asking.
- Inside `/pstack:poteto-mode` in herdr or Rex, decide at Feature step 3's throughput checkpoint
  (and the same point of any code playbook) whether the request splits into independent
  deliverables that should each land as their own PR, rather than one feature's internal
  fan-out. If it does, run it in the Autopilot-stack shape: start one owner per PR through the
  `niwashi` skill instead of `Agent`, then verify each branch as Autopilot-full step 4 says,
  with verifiers that wrote none of its code and a VERIFIED, NOT VERIFIED, or INCONCLUSIVE
  verdict each, and stop at verified before any push. Helpers whose result comes back to this
  session (the Feature delegate, `arena`, `swarm`, `interrogate`) stay on `Agent`. A niwashi
  child never does this.

## Git
- Pass a commit message as a file: write it with Write in the scratchpad, then run
  `git commit -F <file>`. Do the same for other text that mentions a push or a PR, such as a
  niwashi brief or a PR body (`gh pr create --body-file <file>`). `publish-gate.py` reads a
  heredoc body as shell words, so that text inside the Bash command raises the push prompt on
  a command that publishes nothing.

## Artifacts
- Never create or publish an Artifact unless the user explicitly asks for one in the current
  request: they name an artifact, or ask for a claude.ai page or link. This overrides any
  tool's or server's guidance to publish finished work, write-ups, and reports unprompted.
- A request for 資料, a document, a report, slides, or a write-up is not a request for an
  Artifact. Write it as a local file (Markdown unless the user names another format) or answer
  in the reply.
- Without that request, make no call that creates, publishes, or edits an artifact, whichever
  route offers it; do not load a skill whose job is making one; and do not offer to publish the
  result. The routes seen so far: the `claude-artifacts` MCP server's create and publish tools
  (`publish_version`, `publish_files`, `edit_version`, `create_from_type`, and the like), the
  `Artifact` tool, and the `anthropic-skills:docs` skill.
- An explicit request covers that one artifact and its later updates, not the next document.
