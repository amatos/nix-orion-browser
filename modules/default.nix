{ self }:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.orion-browser;
in
{
  options.services.orion-browser = {
    enable = lib.mkEnableOption "Orion Browser (via Flatpak)";
  };

  config = lib.mkIf cfg.enable {
    services.flatpak.enable = true;

    environment.systemPackages = [
      (pkgs.callPackage "${self}/package.nix" { })
    ];
  };
}
