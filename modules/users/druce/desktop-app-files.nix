{ ... }:

{
  config.users.druce.desktopAppFiles =
    { ... }:
    {
      fleet.dotfiles.users.druce = [
        {
          target = ".config/zed/debug.json";
          source = ../../../dotfiles/zed/debug.json;
        }
        {
          target = ".config/zed/settings.json";
          source = ../../../dotfiles/zed/settings.json;
          writable = true;
        }
        {
          target = ".config/cliamp/config.toml";
          source = ../../../dotfiles/cliamp/config.toml;
          writable = true;
        }
      ];
    };
}
