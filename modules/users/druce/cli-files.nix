{ ... }:

{
  config.users.druce.cliFiles =
    { ... }:
    {
      fleet.dotfiles.users.druce = [
        {
          target = ".config/starship.toml";
          source = ../../../dotfiles/starship/starship.toml;
        }
        {
          target = ".config/fastfetch/config.jsonc";
          source = ../../../dotfiles/fastfetch/config.jsonc;
        }
        {
          target = ".config/btop/themes/catppuccin_mocha.theme";
          source = ../../../dotfiles/btop/themes/catppuccin_mocha.theme;
        }
        {
          target = ".config/btop/btop.conf";
          source = ../../../dotfiles/btop/btop.conf;
          writable = true;
        }
        {
          target = ".config/gh/config.yml";
          source = ../../../dotfiles/gh/config.yml;
          writable = true;
        }
      ];
    };
}
