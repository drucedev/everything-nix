{ ... }:

{
  config.users.druce.neovimFiles =
    { ... }:
    let
      nvim = ../../../dotfiles/nvim;
      lua = [
        "init.lua"
        "lua/config/autocmds.lua"
        "lua/config/keymaps.lua"
        "lua/config/lazy.lua"
        "lua/config/options.lua"
        "lua/plugins/colorscheme.lua"
        "lua/plugins/mini.lua"
      ];
    in
    {
      fleet.dotfiles.users.druce = [
        {
          target = ".config/nvim/lazy-lock.json";
          source = nvim + "/lazy-lock.json";
          writable = true;
        }
      ]
      ++ map (path: {
        target = ".config/nvim/${path}";
        source = nvim + "/${path}";
      }) lua;
    };
}
