{ ... }:

{
  config.nixos.thor = {
    fleet.dotfiles.users.druce = [
      {
        target = ".config/niri/cfg/display.kdl";
        source = ../../../dotfiles/niri/outputs/thor.kdl;
      }
      {
        target = ".config/hypr/display.lua";
        source = ../../../dotfiles/hypr/outputs/thor.lua;
      }
    ];
  };
}
