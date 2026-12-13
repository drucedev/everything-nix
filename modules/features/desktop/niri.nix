{ config, ... }:

{
  config.nixos.features.niri =
    { pkgs, ... }:
    {
      environment.systemPackages = config.packageSets.niriSession pkgs;
      programs.niri.enable = true;
      programs.xwayland.enable = true;
    };
}
