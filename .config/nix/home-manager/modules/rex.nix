{ inputs, ... }:
{
  # Rex's own home-manager module installs the rex CLI and runs the personal
  # server as the systemd user service `rex`, so this host does not use
  # `rex server install`: that unit pins an absolute /nix/store path, which
  # every update of rex would leave behind.
  #
  # A switch keeps a running server on its old version (the module's default),
  # because a restart ends every session. Restart it when ready with
  # `systemctl --user restart rex`. Linux only: on macOS the Rex app runs the
  # server and the module refuses services.rex.
  imports = [ inputs.rex.homeManagerModules.default ];

  programs.rex.enable = true;
  services.rex.enable = true;
}
