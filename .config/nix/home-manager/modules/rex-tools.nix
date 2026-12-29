# Rex's config and the programs that run in Rex panes beside the shell or the agent. Import on
# every host that runs the Rex client, which is macOS only for now: mei-ubuntu runs just the
# server (modules/rex.nix) because the client is not built for Linux yet.
# Rex itself is not installed here: on macOS it is the Rex app, installed by hand.
#   diffdeck  uncommitted Git changes of the repositories under a folder, refreshed as files change
#   hiroen    the state of one repository, read-only: changes, commits, branches, worktrees,
#             floated by .config/rex/hiroen.lua, with its keys in .config/hiroen
{
  config,
  inputs,
  pkgs,
  system,
  ...
}:
{
  home.packages = [
    (pkgs.callPackage ../../pkgs/diffdeck.nix { })
    inputs.hiroen.packages.${system}.default
  ];

  xdg.configFile."rex".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/rex";
  xdg.configFile."hiroen".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/hiroen";
}
