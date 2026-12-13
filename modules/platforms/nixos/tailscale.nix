{ ... }:

{
  config.nixos.base = {
    services.tailscale = {
      enable = true;
      openFirewall = true;
    };

    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 3773 ];
  };
}
