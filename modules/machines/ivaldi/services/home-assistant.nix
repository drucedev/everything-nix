{ ... }:

{
  config.nixos.ivaldi =
    { config, ... }:
    let
      dir = config.services.home-assistant.configDir;
    in
    {
      services.home-assistant = {
        enable = true;
        extraComponents = [
          "default_config"
          "esphome"
          "met"
          "radio_browser"
        ];
        config = {
          default_config = { };
          http = {
            server_host = "127.0.0.1";
            use_x_forwarded_for = true;
            trusted_proxies = [ "127.0.0.1" ];
          };
          "automation ui" = "!include automations.yaml";
          "scene ui" = "!include scenes.yaml";
          "script ui" = "!include scripts.yaml";
        };
      };

      systemd.tmpfiles.rules = map (file: "f ${dir}/${file} 0644 hass hass") [
        "automations.yaml"
        "scenes.yaml"
        "scripts.yaml"
      ];

      services.caddy.virtualHosts."ha.home.druce.dev" = {
        useACMEHost = "home.druce.dev";
        extraConfig = "reverse_proxy 127.0.0.1:${toString config.services.home-assistant.config.http.server_port}";
      };

      services.homepage-dashboard.services = [
        {
          Home = [
            {
              "Home Assistant" = {
                href = "https://ha.home.druce.dev";
                icon = "home-assistant.png";
                description = "Smart home";
              };
            }
          ];
        }
      ];
    };
}
