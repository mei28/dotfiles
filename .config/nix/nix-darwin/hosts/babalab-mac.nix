{
  pkgs,
  ...
}:
{
  imports = [
    ../default.nix
    ../config/homebrew.nix
  ];

  # Poppo records Rex agent activity, and Rex runs only on this host, so the cask stays out of
  # config/homebrew.nix, which sbi-mac also reads.
  homebrew.casks = [ "nwiizo/tap/poppo" ];
}
