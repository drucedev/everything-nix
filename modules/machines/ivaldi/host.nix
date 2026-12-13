{
  lib,
  ...
}:

{
  options.nixos.ivaldi = lib.mkOption {
    type = lib.types.deferredModule;
    default = { };
  };

  config.nixos.ivaldi =
    { ... }:
    {
      networking.hostName = "Ivaldi";
      system.stateVersion = "26.05";

      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      nix.gc = {
        automatic = true;
        options = "--delete-older-than 7d";
      };

      networking.networkmanager.enable = true;

      nix.settings.extra-trusted-public-keys = [
        "thor-1:Q18iQ9fEziCrIyCqjYrl9Am+PMj1zq96txG8OY4r+ak="
      ];

      time.timeZone = "Europe/Berlin";
      i18n.defaultLocale = "en_US.UTF-8";
    };
}
