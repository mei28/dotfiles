# Clawd on Desk: the desktop pet that shows what the coding agents are doing.
# The app itself is installed by hand; this module starts it at login.
{ ... }:
let
  launchAtLogin = import ../lib/launch-at-login.nix;
in
{
  # Started from launchd so that it waits for /nix/store: launched earlier, Clawd found
  # ~/.codex/hooks.json dangling and replaced it with its own copy.
  launchd.agents.clawd-on-desk = launchAtLogin "Clawd on Desk";
}
