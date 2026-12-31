{ ... }:

{
  config.users.druce.hyprlandFiles =
    { config, ... }:
    let
      selected = map (f: f.target) (config.fleet.dotfiles.users.druce or [ ]);
      display = ".config/hypr/display.lua";
    in
    {
      assertions = [
        {
          assertion = builtins.elem ".config/hypr/hyprland.lua" selected -> builtins.elem display selected;
          message = "Druce's Hyprland files require ${display}; the machine must supply it.";
        }
      ];

      fleet.dotfiles.users.druce = [
        {
          target = ".config/hypr/hyprland.lua";
          source = ../../../dotfiles/hypr/hyprland.lua;
        }
      ];
    };
}
