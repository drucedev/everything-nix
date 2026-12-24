{ ... }:

{
  config.users.druce.niriFiles =
    { config, ... }:
    let
      niri = ../../../dotfiles/niri;
      selected = map (f: f.target) (config.fleet.dotfiles.users.druce or [ ]);
      display = ".config/niri/cfg/display.kdl";
      shared = [
        "config.kdl"
        "cfg/animation.kdl"
        "cfg/autostart.kdl"
        "cfg/input.kdl"
        "cfg/keybinds.kdl"
        "cfg/layout.kdl"
        "cfg/misc.kdl"
        "cfg/rules.kdl"
      ];
    in
    {
      assertions = [
        {
          assertion = builtins.elem ".config/niri/config.kdl" selected -> builtins.elem display selected;
          message = "Druce's Niri files include ${display}; the machine must supply it.";
        }
      ];

      fleet.dotfiles.users.druce = map (path: {
        target = ".config/niri/${path}";
        source = niri + "/${path}";
      }) shared;
    };
}
