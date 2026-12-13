{ ... }:

{
  config.nixos.features.development =
    { ... }:
    {
      programs.nix-ld.enable = true;
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
    };
}
