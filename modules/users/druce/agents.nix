{ config, ... }:

{
  config.users.druce.agents =
    { pkgs, ... }:
    {
      users.users.druce.packages = config.packageSets.desktopAgents pkgs;
    };
}
