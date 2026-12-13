{ ... }:

{
  config.nixos.ivaldi =
    { pkgs, ... }:
    let
      thorKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPH75Me4yVpJkd6cB1LLGibTID5yHMLtPvCM9qgGtpM7 druce@thor";
    in
    {
      users.users.druce.openssh.authorizedKeys.keys = [ thorKey ];

      users.groups.agent = { };
      users.users.agent = {
        isNormalUser = true;
        uid = 1001;
        description = "T3 Code and coding agents";
        group = "agent";
        linger = true;
        shell = pkgs.bashInteractive;
        openssh.authorizedKeys.keys = [ thorKey ];
      };

      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "no";
          AllowUsers = [
            "druce"
            "agent"
          ];
          MaxAuthTries = 3;
          LoginGraceTime = 30;
        };
        openFirewall = false;
      };

      security.sudo.execWheelOnly = true;

      networking.firewall.interfaces.enp1s0.allowedTCPPorts = [
        22
        3773
      ];
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];
    };
}
