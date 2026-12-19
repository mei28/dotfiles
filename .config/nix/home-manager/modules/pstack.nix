# pstack (poteto's agent workflow plugin for Claude Code), loaded as a session plugin through
# CLAUDE_CODE_PLUGIN_DIRS. Import only on hosts that should have it: enabledPlugins in the
# shared .claude/settings.json would install it on every host.
# Update: bump `rev` to the latest commit touching harness/pstack/claude-code, replace `hash`
# (`nix flake prefetch github:cursor/plugins/<rev>`), and update the pstack row of
# .claude/skills/UPSTREAM.md in the same commit.
# The store is read-only, so poteto-mode's scripts/watch-pr (it runs `bun install` in place)
# does not work from here.
{ pkgs, ... }:
let
  plugins = pkgs.fetchFromGitHub {
    owner = "cursor";
    repo = "plugins";
    rev = "aa9d1dfec8a1e0a24e6cd71fb4f85d8ce66e75cb";
    hash = "sha256-6wOkJsopuLqWx6L+3lY41EQVU7k956MBTOnxwnrr1kg=";
  };
in
{
  home.sessionVariables.CLAUDE_CODE_PLUGIN_DIRS = "${plugins}/harness/pstack/claude-code";
}
