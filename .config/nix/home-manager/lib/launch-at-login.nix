# launchd agent that opens a macOS app at login, in the background.
# Apps that read links routed through /nix/store start this way rather than from Login Items:
# a Login Item can launch before the encrypted Nix Store volume mounts, while home-manager
# runs each agent through /bin/wait4path /nix/store first (waitForNixStore, on by default).
app: {
  enable = true;
  config = {
    ProgramArguments = [
      "/usr/bin/open"
      "-g"
      "-a"
      app
    ];
    RunAtLoad = true;
  };
}
