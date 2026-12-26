{
  description = "Multi-platform configuration for Mac and Linux";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    neovim-nightly-overlay.url = "github:nix-community/neovim-nightly-overlay";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    cliperge = {
      url = "github:mei28/cliperge";
    };
    sgh = {
      url = "github:mei28/sgh";
    };
    portsage = {
      url = "github:mei28/PortSage";
    };
    bonsai = {
      url = "github:mei28/bonsai";
    };
    hiroen = {
      # git+https asks git for the credentials while the repository is private. Once it is
      # public, "github:mei28/hiroen" does. Only babalab-mac uses it, and nix fetches an input
      # when something uses it, so CI and the other hosts need no access.
      url = "git+https://github.com/mei28/hiroen";
    };
    kasane = {
      url = "github:mei28/kasane";
    };
    herdr = {
      url = "github:herdrdev/herdr/v0.9.5";
    };
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tmux-mutagen-status = {
      url = "github:mei28/tmux-mutagen-status";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nix-darwin,
      flake-utils,
      neovim-nightly-overlay,
      ...
    }@inputs:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [
            neovim-nightly-overlay.overlays.default
            (final: prev: {
              neovim-unwrapped = prev.neovim-unwrapped.overrideAttrs (_: {
                doCheck = false;
              });
              neovim = prev.neovim.overrideAttrs (_: {
                doCheck = false;
              });
            })
          ];
        };
      in
      {
        formatter = pkgs.nixfmt;

        # Standalone builds for the custom packages (`nix build .#suiko`).
        packages = {
          diffdeck = pkgs.callPackage ./.config/nix/pkgs/diffdeck.nix { };
          rex-explorer = pkgs.callPackage ./.config/nix/pkgs/rex-explorer.nix { };
          suiko = pkgs.callPackage ./.config/nix/pkgs/suiko.nix { };
          textlint-ja = pkgs.callPackage ./.config/nix/pkgs/textlint-ja { };
        };

        # Home Manager + nix-darwin
        # 属性名は username 非依存。実 username は各 profile が
        # builtins.getEnv "USER" で動的解決 (--impure 必須)
        legacyPackages = {
          inherit (pkgs) home-manager;

          # Home Manager configurations (per host)
          homeConfigurations.babalab-mac = home-manager.lib.homeManagerConfiguration {
            pkgs = pkgs;
            extraSpecialArgs = {
              inherit inputs system;
            };
            modules = [ ./.config/nix/home-manager/hosts/babalab-mac.nix ];
          };

          homeConfigurations.sbi-mac = home-manager.lib.homeManagerConfiguration {
            pkgs = pkgs;
            extraSpecialArgs = {
              inherit inputs system;
            };
            modules = [ ./.config/nix/home-manager/hosts/sbi-mac.nix ];
          };

          homeConfigurations.qia-aws = home-manager.lib.homeManagerConfiguration {
            pkgs = pkgs;
            extraSpecialArgs = {
              inherit inputs system;
            };
            modules = [ ./.config/nix/home-manager/hosts/qia-aws.nix ];
          };

          homeConfigurations.mei-ubuntu = home-manager.lib.homeManagerConfiguration {
            pkgs = pkgs;
            extraSpecialArgs = {
              inherit inputs system;
            };
            modules = [ ./.config/nix/home-manager/hosts/mei-ubuntu.nix ];
          };

          homeConfigurations.sbi-superpod = home-manager.lib.homeManagerConfiguration {
            pkgs = pkgs;
            extraSpecialArgs = {
              inherit inputs system;
            };
            modules = [ ./.config/nix/home-manager/hosts/sbi-superpod.nix ];
          };

          # macOS (nix-darwin, per host)
          darwinConfigurations.babalab-mac = nix-darwin.lib.darwinSystem {
            system = "aarch64-darwin";
            modules = [
              ./.config/nix/nix-darwin/hosts/babalab-mac.nix
              inputs.kasane.darwinModules.default
            ];
          };

          darwinConfigurations.sbi-mac = nix-darwin.lib.darwinSystem {
            system = "aarch64-darwin";
            modules = [
              ./.config/nix/nix-darwin/hosts/sbi-mac.nix
              inputs.kasane.darwinModules.default
            ];
          };
        };
      }
    );
}
