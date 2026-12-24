{ ... }:

{
  config.nixos.thor = {
    fleet.dotfiles.users.druce = [
      {
        target = ".config/niri/cfg/display.kdl";
        source = ../../../dotfiles/niri/outputs/thor.kdl;
      }
    ];
  };
}
