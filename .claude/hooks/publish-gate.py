"""PreToolUse hook for Claude Code's Bash tool: send git push, gh pr create, and gh pr merge
to a permission prompt.

AGENTS.md requires the user's approval for every push, PR, and PR merge. Auto mode runs a push
to the working repository and a matching PR without a prompt, and a permissions.ask rule such
as Bash(git push *) matches only commands that begin with it, so it misses `git -C <dir> push`.
This hook reads the whole command instead, and the prompt it raises is the approval.

Output contract:
- exit 0, no output: not a publish command.
- exit 0, an "ask" decision: a publish command, or a command that mentions one but cannot be
  tokenized.
- exit 2: the input is not what Claude Code sends. Exit 2 blocks the Bash call on every Claude
  Code version, so a broken hook stops pushes instead of letting them through.

Not covered: commands inside quotes, such as `sh -c 'git push'` or `out="$(git push)"`, and
git aliases (none of the current ones push). Reading inside quotes would also read every commit
message that mentions a push, and ask on each of those commits.

Read too much: a heredoc body. shlex does not know heredocs, so a body is read as words. A body
that names a publish command, or that matches CANDIDATE and holds an apostrophe, asks although
the command publishes nothing. CLAUDE.md therefore passes commit messages and other
such text as files (`git commit -F <file>`) instead of heredocs.
"""

import json
import os
import re
import shlex
import sys

# Cheap filter: only commands that mention a publish word get tokenized. Most commands that
# shlex cannot split (heredocs with an apostrophe) never reach shlex this way.
CANDIDATE = re.compile(r"\bpush\b|\bpr\b.*\b(?:create|merge)\b", re.DOTALL)

# git options placed before the subcommand that take their value as the next word.
GIT_OPTIONS_WITH_VALUE = {
    "-C",
    "-c",
    "--git-dir",
    "--work-tree",
    "--namespace",
    "--config-env",
}
GH_OPTIONS_WITH_VALUE = {"-R", "--repo"}
GH_PUBLISH = {("pr", "create"), ("pr", "merge")}


def git_subcommand(words):
    """Return the subcommand of the git call whose arguments start at words[0]."""
    i = 0
    while i < len(words):
        word = words[i]
        if word in GIT_OPTIONS_WITH_VALUE:
            i += 2
        elif word.startswith("-"):
            i += 1
        else:
            return word
    return None


def gh_command(words):
    """Return the first two non-option words of the gh call whose arguments start at words[0]."""
    found = []
    i = 0
    while i < len(words) and len(found) < 2:
        word = words[i]
        if word in GH_OPTIONS_WITH_VALUE:
            i += 2
        elif word.startswith("-"):
            i += 1
        else:
            found.append(word)
            i += 1
    return tuple(found)


def publish_command(command):
    """Name the publish command in `command`, or return None when there is none.

    Every word whose basename is git or gh is checked, not only the first word of each simple
    command, so `if ...; then git push; fi`, `(git push)`, and `env X=1 git push` are caught.
    A word like `echo git push` then also asks; that costs one extra prompt.
    """
    lexer = shlex.shlex(command, posix=True, punctuation_chars=True)
    lexer.whitespace_split = True
    # shlex starts a comment at any `#`, even inside a word like `a#b`, and drops the rest of
    # the line, where bash only does so at the start of a word. Reading comments as words
    # can only add prompts, never hide a push.
    lexer.commenters = ""
    words = list(lexer)
    for i, word in enumerate(words):
        name = os.path.basename(word)
        rest = words[i + 1 :]
        if name == "git" and git_subcommand(rest) == "push":
            return "git push"
        if name == "gh" and gh_command(rest) in GH_PUBLISH:
            return "gh " + " ".join(gh_command(rest))
    return None


def ask(reason):
    json.dump(
        {
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "ask",
                "permissionDecisionReason": reason,
            }
        },
        sys.stdout,
    )


def main():
    payload = json.load(sys.stdin)
    command = payload["tool_input"]["command"]
    if not isinstance(command, str):
        raise TypeError(f"tool_input.command is {type(command).__name__}, not str")
    if not CANDIDATE.search(command):
        return 0
    try:
        found = publish_command(command)
    except ValueError as exc:
        # An unclosed quote in a command that mentions push is a state real commands reach,
        # so the human decides instead of the hook guessing.
        ask(
            f"publish-gate could not tokenize this command ({exc}); "
            "approve only if it does not push or open or merge a PR"
        )
        return 0
    if found:
        ask(f"{found} needs the user's approval (AGENTS.md Hard Rules)")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    # Broad on purpose: an uncaught exception exits 1, which Claude Code treats as a
    # non-blocking error and runs the command anyway. Exit 2 blocks it on every version.
    except Exception as exc:  # noqa: BLE001
        print(f"publish-gate: {exc!r}", file=sys.stderr)
        sys.exit(2)
