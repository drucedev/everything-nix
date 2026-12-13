{ ... }:

{
  config.nixos.profiles.workstation =
    { pkgs, ... }:
    {
      fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
    };
}
