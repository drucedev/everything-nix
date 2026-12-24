{
  config,
  lib,
  ...
}:

let
  packages = config.packageSets;
in
{
  options.nixos.ivaldi = lib.mkOption {
    type = lib.types.deferredModule;
    default = { };
  };

  config.nixos.ivaldi = lib.mkMerge [
    config.nixos.features.development
    config.nixos.features.t3codeAccess
    config.users.druce.cliFiles
    config.users.druce.zshFiles
    config.users.druce.neovimFiles
    (
      { pkgs, ... }:
      {
        networking.hostName = "Ivaldi";
        system.stateVersion = "26.05";

        environment.systemPackages =
          packages.essentials pkgs
          ++ packages.shell pkgs
          ++ packages.development pkgs
          ++ packages.serverAgents pkgs;

        fleet.t3codeAccess.lanInterface = "enp1s0";

        boot.loader.systemd-boot.enable = true;
        boot.loader.efi.canTouchEfiVariables = true;

        nix.gc = {
          automatic = true;
          options = "--delete-older-than 7d";
        };
        nix.optimise.automatic = true;

        networking.networkmanager.enable = true;

        nix.settings.extra-trusted-public-keys = [
          "thor-1:Q18iQ9fEziCrIyCqjYrl9Am+PMj1zq96txG8OY4r+ak="
        ];

        time.timeZone = "Europe/Berlin";
        i18n.defaultLocale = "en_US.UTF-8";
      }
    )
  ];
}
