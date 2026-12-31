{
  config,
  lib,
  ...
}:

let
  packages = config.packageSets;
in
{
  options.nixos.thor = lib.mkOption {
    type = lib.types.deferredModule;
    default = { };
  };

  config.nixos.thor = lib.mkMerge [
    config.nixos.profiles.workstation
    config.nixos.features.niri
    config.nixos.features.hyprland
    config.nixos.features.niriGreeter
    config.nixos.features.nvidia
    config.nixos.features.development
    config.nixos.features.t3codeAccess
    config.users.druce.cliFiles
    config.users.druce.zshFiles
    config.users.druce.neovimFiles
    config.users.druce.desktopAppFiles
    config.users.druce.desktopSessionFiles
    config.users.druce.niriFiles
    config.users.druce.hyprlandFiles
    config.users.druce.cli
    config.users.druce.desktop
    config.users.druce.development
    config.users.druce.agents
    config.users.druce.rebuild
    (
      { config, pkgs, ... }:
      {
        networking.hostName = "Thor";
        system.stateVersion = "26.05";

        environment.systemPackages = packages.essentials pkgs;

        fleet.niriGreeter.output = "DP-5";
        fleet.t3codeAccess.lanInterface = "wlo1";

        services.displayManager.defaultSession = "niri";
        programs.steam.enable = true;
        environment.sessionVariables.T3CODE_PORT = toString config.fleet.t3codeAccess.port;

        boot.loader.efi.canTouchEfiVariables = true;
        boot.loader.limine = {
          enable = true;
          efiSupport = true;
          efiInstallAsRemovable = true;
          maxGenerations = 10;
        };
        boot.kernelPackages = pkgs.linuxPackages_zen;

        networking.networkmanager.enable = true;

        nix.settings.secret-key-files = [ "/etc/nix/thor-signing-key" ];

        time.timeZone = "Europe/Berlin";

        i18n.defaultLocale = "en_US.UTF-8";
        i18n.extraLocaleSettings = {
          LC_ADDRESS = "de_DE.UTF-8";
          LC_IDENTIFICATION = "de_DE.UTF-8";
          LC_MEASUREMENT = "de_DE.UTF-8";
          LC_MONETARY = "de_DE.UTF-8";
          LC_NAME = "de_DE.UTF-8";
          LC_NUMERIC = "de_DE.UTF-8";
          LC_PAPER = "de_DE.UTF-8";
          LC_TELEPHONE = "de_DE.UTF-8";
          LC_TIME = "de_DE.UTF-8";
        };

        powerManagement.cpuFreqGovernor = "performance";
      }
    )
  ];
}
