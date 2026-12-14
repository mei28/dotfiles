# Programs that run in Rex panes beside the shell or the agent. Import on every host that runs Rex.
# Rex itself is not installed here: on macOS it is the Rex app, installed by hand, and on Linux
# it comes from modules/rex.nix.
#   diffdeck  uncommitted Git changes of the repositories under a folder, refreshed as files change
{ pkgs, ... }:
{
  home.packages = [
    (pkgs.callPackage ../../pkgs/diffdeck.nix { })
  ];
}
