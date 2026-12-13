{ ... }:

{
  config.nixos.features.niri =
    { ... }:
    {
      programs.niri.enable = true;
      programs.xwayland.enable = true;
    };
}
