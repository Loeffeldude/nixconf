{
  description = "My NixOS configurations";

  inputs = {
    # we live on the edge man
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-25.11";
    ghidra-mcp.url = "github:mugiwarix/ghidra-extensions.mcp";
    ghidra-mcp.flake = false;
    opencode.url = "github:anomalyco/opencode/?ref=v1.18.34";
    opencode.inputs.nixpkgs.follows = "nixpkgs";
    chatgpt-desktop.url = "github:danielbodart/chatgpt-desktop";
    chatgpt-desktop.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.6.0";
    mac-app-util = {
      url = "github:hraban/mac-app-util";
      inputs.nixpkgs.follows = "nixpkgs"; # temporarily override nixpkgs url to get SBCL v2.6.6
    };

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    darwin.url = "github:lnl7/nix-darwin";
    darwin.inputs.nixpkgs.follows = "nixpkgs";

    nix-alien.url = "github:thiagokokada/nix-alien";
    nix-index-database.follows = "nix-alien/nix-index-database";

    nixos-wsl.url = "github:nix-community/NixOS-WSL/main";
  };

  outputs = inputs@{ self, nixpkgs, home-manager, darwin, nixos-wsl, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      nixosConfigurations = {
        qemu = nixpkgs.lib.nixosSystem rec {
          system = "x86_64-linux";
          specialArgs = { inherit self system; flake-inputs = inputs; };
          modules = [ ./hosts/qemu/default.nix ];
        };

        t500 = nixpkgs.lib.nixosSystem rec {
          system = "x86_64-linux";
          specialArgs = { inherit self system; flake-inputs = inputs; };
          modules = [ ./hosts/t500/default.nix ];
        };

        t15 = nixpkgs.lib.nixosSystem rec {
          system = "x86_64-linux";
          specialArgs = { inherit self system; flake-inputs = inputs; };
          modules = [ ./hosts/t15/default.nix ];
        };
        ms7e57 = nixpkgs.lib.nixosSystem rec {
          system = "x86_64-linux";
          specialArgs = { inherit self system; flake-inputs = inputs; };
          modules = [ ./hosts/ms7e57/default.nix ];
        };
        wsl = nixpkgs.lib.nixosSystem rec {
          system = "x86_64-linux";
          specialArgs = { inherit self system; flake-inputs = inputs; };
          modules = [
            ./hosts/wsl
          ];
        };
        live = nixpkgs.lib.nixosSystem rec {
          system = "x86_64-linux";
          specialArgs = { inherit self system; flake-inputs = inputs; };
          modules = [
            "${nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
            ./hosts/live
          ];
        };
        docker = nixpkgs.lib.nixosSystem rec {
          system = "x86_64-linux";
          specialArgs = { inherit self system; flake-inputs = inputs; };
          modules = [ ./hosts/docker/default.nix ];
        };
      };

      packages.${system} = {
        dockerImage = pkgs.dockerTools.buildLayeredImage {
          name = "nixos-container";
          tag = "latest";
          contents = [ self.nixosConfigurations.docker.config.system.build.toplevel ];
          config = {
            Cmd = [ "${self.nixosConfigurations.docker.config.system.build.toplevel}/init" ];
          };
        };
      };

      devShells.${system} = {
        default = pkgs.mkShell {
          packages = [
            pkgs.pre-commit
            pkgs.just
          ];
        };
      };
      # FIXME: should probably make this nicer with a func can't be asked atm
      devShells.aarch64-darwin = {
        default = pkgs.mkShell {
          packages = [
            pkgs.pre-commit
            pkgs.just
          ];
        };
      };
      darwinConfigurations =
        {
          vm = darwin.lib.darwinSystem
            {
              modules = [ ./hosts/darwin/vm.nix ];
              specialArgs = {
                flake-inputs = inputs;
                self = self;
              };
            };
          "Nicos-MacBook-Pro" = darwin.lib.darwinSystem
            {
              modules = [ ./hosts/darwin/nicostartupwerk.nix ];
              specialArgs = {
                flake-inputs = inputs;
                self = self;
              };
            };

          nicostartupwerk = darwin.lib.darwinSystem
            {
              modules = [ ./hosts/darwin/nicostartupwerk.nix ];
              specialArgs = {
                flake-inputs = inputs;
                self = self;
              };
            };
        };
      # TODO: add homemanger config for home-manager only systems

      # homeManagerConfigurations = {
      #   "${config.primaryUser}" = home-manager.lib.homeManagerConfiguration {
      #     pkgs = nixpkgs.legacyPackages."x86_64-linux";
      #     extraSpecialArgs = { flake-inputs = inputs; };
      #     modules = [ ./modules/home/default.nix ];
      #   };
      # };
    };
}
