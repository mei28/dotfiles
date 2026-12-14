# Clawd on Desk: the desktop pet that shows what the coding agents are doing.
# The app itself is installed by hand; this module starts it at login and keeps its Codex
# hooks in ~/.codex/hooks.json.
{ ... }:
let
  launchAtLogin = import ../lib/launch-at-login.nix;
in
{
  # Started from launchd so that it waits for /nix/store: launched earlier, Clawd found
  # ~/.codex/hooks.json dangling and replaced it with its own copy.
  launchd.agents.clawd-on-desk = launchAtLogin "Clawd on Desk";

  # At every launch Clawd compares its entries in ~/.codex/hooks.json with the command and
  # timeouts it would write, and rewrites the file on any difference (hooks/codex-install-utils.js
  # in the app). The rewrite replaces the file, so home-manager's link turns into a regular file
  # and the next switch stops. .codex/hooks.json therefore carries Clawd's entries exactly as
  # Clawd writes them, and this host gets that file.
  dotfiles.codex.clawdHooks = true;
}
