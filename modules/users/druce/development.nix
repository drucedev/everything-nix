{ config, ... }:

{
  config.users.druce.development =
    { pkgs, ... }:
    {
      users.users.druce.packages = config.packageSets.development pkgs;
    };
}
