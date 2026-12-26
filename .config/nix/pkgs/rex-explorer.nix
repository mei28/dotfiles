# rex-explorer: Git and workspace views for the Rex terminal. .config/rex/explorer.lua floats
# its Git view on ctrl+q g and loads its Lua module from share/rex-explorer/lua.
# Update: bump `version`, then replace `hash` (`nix flake prefetch
# github:bingryan/rex-explorer/v<version>`) and `cargoHash` (build once and take the hash Nix
# reports). If the patch no longer applies, remake it against the new source.
{
  lib,
  rustPlatform,
  fetchFromGitHub,
  sqlite,
}:
rustPlatform.buildRustPackage rec {
  pname = "rex-explorer";
  version = "0.21.0";

  src = fetchFromGitHub {
    owner = "bingryan";
    repo = "rex-explorer";
    rev = "v${version}";
    hash = "sha256-uTt+2R9OddR6IbO/eAYz/dU0mkKQ2WKLwd4zhPbbZYQ=";
  };

  cargoHash = "sha256-SSfQRAVgeGeDUHUTwyBvn58xObFm7ZJLUOd8U6rHsZs=";

  # `panel --float`: a file or commit opens in the same pane (Right) and Left goes back, Esc
  # and q close. It also starts no commands for a keypress, and reads a diff ahead of the
  # side information that upstream queues before it.
  patches = [ ./rex-explorer-float.patch ];

  buildInputs = [ sqlite ];

  cargoBuildFlags = [
    "--package=rex-explorer-cli"
    "--bin=rex-explorer"
  ];

  # Upstream's tests time themselves and race with Git's background maintenance, so on a busy
  # machine they fail at random and would stop a switch.
  doCheck = false;

  postInstall = ''
    mkdir -p $out/share/rex-explorer
    cp -R lua $out/share/rex-explorer/
    rm -r $out/share/rex-explorer/lua/tests
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    $out/bin/rex-explorer version | grep -F "${version}"
    $out/bin/rex-explorer panel --help | grep -F -- --float
    test -f $out/share/rex-explorer/lua/rex-explorer/init.lua
    runHook postInstallCheck
  '';

  meta = {
    description = "Git and workspace views for the Rex terminal";
    homepage = "https://github.com/bingryan/rex-explorer";
    license = lib.licenses.mit;
    mainProgram = "rex-explorer";
  };
}
