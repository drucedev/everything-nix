{ ... }:

{
  config.nixos.base = {
    nixpkgs.config.allowUnfree = true;
  };
}
