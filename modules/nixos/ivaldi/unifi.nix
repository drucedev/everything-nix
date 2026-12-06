{ ... }:

{
  config.nixos.ivaldi = {
    services.caddy.virtualHosts."unifi.home.druce.dev" = {
      useACMEHost = "home.druce.dev";
      extraConfig = ''
        import authelia
        reverse_proxy https://192.168.1.1 {
          header_up Host {hostport}
          transport http {
            tls_insecure_skip_verify
            versions 1.1
          }
        }
      '';
    };

    services.homepage-dashboard.services = [
      {
        Network = [
          {
            UniFi = {
              href = "https://unifi.home.druce.dev/network/default/dashboard";
              icon = "unifi.png";
              description = "Network dashboard";
            };
          }
        ];
      }
    ];
  };
}
