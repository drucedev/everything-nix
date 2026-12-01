{ ... }:

{
  config.users.druce =
    { pkgs, ... }:
    {
      users.users.druce = {
        isNormalUser = true;
        description = "Andrei Kukharau";
        extraGroups = [
          "networkmanager"
          "wheel"
          "kvm"
        ];
        shell = pkgs.zsh;
      };
    };
}
