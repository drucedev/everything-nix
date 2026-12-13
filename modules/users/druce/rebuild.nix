{ ... }:

{
  config.users.druce.rebuild =
    { config, ... }:
    let
      files = config.fleet.dotfiles.users.druce or [ ];
    in
    {
      assertions = [
        {
          assertion =
            builtins.any (f: f.target == ".config/zsh/rebuild.zsh") files
            -> builtins.any (
              f: f.target == ".config/zsh/.zshrc" && f.source == ../../../dotfiles/zsh/common/.zshrc
            ) files;
          message = "Druce's rebuild aliases require the managed Zsh startup file (zshFiles).";
        }
      ];

      fleet.dotfiles.users.druce = [
        {
          target = ".config/zsh/rebuild.zsh";
          source = ../../../dotfiles/zsh/thor/rebuild.zsh;
        }
      ];
    };
}
