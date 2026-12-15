{ config, pkgs, flake-inputs, lib, ... }:
with lib;
let cfg = config.apps;

in {
  imports = [
    flake-inputs.nix-flatpak.homeManagerModules.nix-flatpak
    ./dev.nix
    ./gaming.nix
    ./media.nix
    ./misc.nix
    ./productivity.nix
    ./social.nix
    ./ai.nix
  ];
  config = mkIf cfg.enable {
    # Configure nix-flatpak
    services.flatpak = { enable = lib.mkForce true; };

  };
}
