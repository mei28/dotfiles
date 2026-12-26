# Rex's config and the programs that run in Rex panes beside the shell or the agent. Import on
# every host that runs the Rex client, which is macOS only for now: mei-ubuntu runs just the
# server (modules/rex.nix) because the client is not built for Linux yet.
# Rex itself is not installed here: on macOS it is the Rex app, installed by hand.
#   diffdeck      uncommitted Git changes of the repositories under a folder, refreshed as files change
#   rex-explorer  Git view with changes, commits and branches, floated by .config/rex/explorer.lua
#   hiroen        the state of one repository, read-only: changes, commits, branches, worktrees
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
    (pkgs.callPackage ../../pkgs/rex-explorer.nix { })
    inputs.hiroen.packages.${system}.default
  ];

  xdg.configFile."rex".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/rex";
}
