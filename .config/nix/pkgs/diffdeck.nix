# diffdeck: terminal viewer for uncommitted Git changes across the repositories under a folder.
# Used from Rex, in a pane beside the agent, so only hosts that run Rex install it.
# Update: bump `version`, then replace `hash` (`nix flake prefetch github:sab1tm/diffdeck/v<version>`)
# and `vendorHash` (build once and take the hash Nix reports). If the patch no longer applies,
# remake it against the new source.
{
  lib,
  buildGoModule,
  fetchFromGitHub,
  git,
}:
buildGoModule rec {
  pname = "diffdeck";
  version = "0.1.3";

  src = fetchFromGitHub {
    owner = "sab1tm";
    repo = "diffdeck";
    rev = "v${version}";
    hash = "sha256-MI4Nxs97NDO/+YUtA2FSHRsjRyWPAWXlJ8lQ7MaglYE=";
  };

  vendorHash = "sha256-dlCgoXO9qmixah5B2ghOiMXJMdMsmXbcD+10P05mgPE=";

  # Esc in the file tree quits, so Esc backs out of a diff and then out of DiffDeck. The
  # second patch, on top of the first, adds gitui's keys for moving between tree and diff.
  patches = [
    ./diffdeck-esc-quits.patch
    ./diffdeck-gitui-keys.patch
  ];

  # The same flags as upstream's .goreleaser.yaml, so `diffdeck --version` names the release.
  env.CGO_ENABLED = 0;
  ldflags = [
    "-s"
    "-w"
    "-X main.version=${version}"
  ];

  # The worktree tests run real git commands in temporary repositories.
  nativeCheckInputs = [ git ];

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    $out/bin/diffdeck --version | grep -F "${version}"
    runHook postInstallCheck
  '';

  meta = {
    description = "Terminal viewer for uncommitted Git changes across many repositories";
    homepage = "https://github.com/sab1tm/diffdeck";
    license = lib.licenses.mit;
    mainProgram = "diffdeck";
  };
}
