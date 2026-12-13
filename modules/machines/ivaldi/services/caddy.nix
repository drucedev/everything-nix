{ ... }:

{
  config.nixos.ivaldi =
    { config, ... }:
    {
      services.tailscale.extraSetFlags = [ "--advertise-routes=192.168.1.5/32" ];

      networking.firewall.interfaces = {
        enp1s0.allowedTCPPorts = [ 443 ];
        tailscale0.allowedTCPPorts = [ 443 ];
      };

      age.secrets.desec.file = ../../../../secrets/desec.age;

      security.acme = {
        acceptTerms = true;
        certs."home.druce.dev" = {
          extraDomainNames = [ "*.home.druce.dev" ];
          dnsProvider = "desec";
          environmentFile = config.age.secrets.desec.path;
          group = config.services.caddy.group;
        };
      };

      systemd.services."acme-order-renew-home.druce.dev".environment = {
        DESEC_PROPAGATION_TIMEOUT = "600";
        DESEC_POLLING_INTERVAL = "10";
      };

      services.caddy.enable = true;
    };
}
