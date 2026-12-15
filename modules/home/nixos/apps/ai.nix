{ lib, config, pkgs, flake-inputs, ... }:
with lib;
let cfg = config.apps;

in {
  config = mkIf cfg.dev.enable {
    home.packages = [
      flake-inputs.chatgpt-desktop.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };
}
