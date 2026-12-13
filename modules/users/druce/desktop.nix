{ config, ... }:

{
  config.users.druce.desktop =
    { pkgs, ... }:
    {
      users.users.druce.packages = config.packageSets.desktop pkgs;
    };
}
