{ ... }:

{
  config.nixos.thor =
    { ... }:
    {
      programs.zsh.shellAliases = {
        uu-thor = "(cd ~/everything-nix && git pull && sudo nixos-rebuild switch --flake .#Thor && agentik update && needs-reboot)";
        uu-ivaldi = "(cd ~/everything-nix && git pull && nixos-rebuild switch --flake .#Ivaldi --target-host druce@ivaldi.lan --ask-sudo-password && ssh agent@ivaldi.lan agentik update && ssh druce@ivaldi.lan needs-reboot)";
        uu = "uu-thor && uu-ivaldi";
      };

      environment.sessionVariables.T3CODE_PORT = "3773";
      networking.firewall.interfaces."wlo1".allowedTCPPorts = [ 3773 ];

      programs.nix-ld.enable = true;
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
    };
}
