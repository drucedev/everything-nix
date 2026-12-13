{ config, ... }:

{
  config.users.druce.cli =
    { pkgs, ... }:
    {
      users.users.druce.packages = config.packageSets.shell pkgs;
    };
}
