{ ... }:

{
  config.nixos.ivaldi =
    { config, ... }:
    {
      services.homepage-dashboard = {
        enable = true;
        allowedHosts = "home.druce.dev";
      };

      services.caddy.virtualHosts."home.druce.dev" = {
        useACMEHost = "home.druce.dev";
        extraConfig = ''
          import authelia
          reverse_proxy 127.0.0.1:${toString config.services.homepage-dashboard.listenPort}
        '';
      };
    };
}
