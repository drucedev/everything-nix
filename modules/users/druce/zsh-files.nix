{ ... }:

{
  config.users.druce.zshFiles =
    { ... }:
    let
      zsh = ../../../dotfiles/zsh;
      common = [
        ".zprofile"
        ".zshenv"
        ".zshrc"
        "alias.zsh"
        "completion.zsh"
        "env.zsh"
        "history.zsh"
        "plugin.zsh"
        "tool.zsh"
      ];
    in
    {
      fleet.dotfiles.users.druce = [
        {
          target = ".zshenv";
          source = zsh + "/bootstrap/.zshenv";
        }
        {
          target = ".config/zsh/linux.zsh";
          source = zsh + "/linux/linux.zsh";
        }
      ]
      ++ map (name: {
        target = ".config/zsh/${name}";
        source = zsh + "/common/${name}";
      }) common;
    };
}
