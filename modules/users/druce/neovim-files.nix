{ config, ... }:

let
  packages = config.packageSets;
in
{
  config.users.druce.neovimFiles =
    { pkgs, ... }:
    {
      users.users.druce.packages = packages.neovimPlugins pkgs;
      environment.pathsToLink = [ "/share/nvim/site" ];

      fleet.dotfiles.users.druce = [
        {
          target = ".config/nvim/init.lua";
          source = ../../../dotfiles/nvim/init.lua;
        }
      ];
    };
}
