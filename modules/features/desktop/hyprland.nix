{ config, ... }:

{
  config.nixos.features.hyprland =
    { pkgs, ... }:
    {
      environment.systemPackages = config.packageSets.hyprlandSession pkgs;
      programs.hyprland.enable = true;
    };
}
