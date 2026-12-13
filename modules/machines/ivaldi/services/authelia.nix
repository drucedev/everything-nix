{ ... }:

{
  config.nixos.ivaldi =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      state = "/var/lib/authelia-main";
    in
    {
      age.secrets.authelia-users = {
        file = ../../../../secrets/authelia-users.age;
        owner = config.services.authelia.instances.main.user;
      };

      services.authelia.instances.main = {
        enable = true;
        secrets = {
          jwtSecretFile = "${state}/jwt-secret";
          storageEncryptionKeyFile = "${state}/storage-key";
        };
        settings = {
          theme = "auto";
          log.level = "info";
          server.address = "tcp://127.0.0.1:9091/";
          authentication_backend = {
            file.path = config.age.secrets.authelia-users.path;
            password_reset.disable = true;
          };
          access_control = {
            default_policy = "deny";
            rules = [
              {
                domain = [
                  "home.druce.dev"
                  "*.home.druce.dev"
                ];
                policy = "two_factor";
              }
            ];
          };
          session.cookies = [
            {
              domain = "home.druce.dev";
              authelia_url = "https://auth.home.druce.dev";
              default_redirection_url = "https://home.druce.dev";
            }
          ];
          storage.local.path = "${state}/db.sqlite3";
          notifier.filesystem.filename = "${state}/notifications.txt";
          totp.issuer = "home.druce.dev";
        };
      };

      systemd.services.authelia-main.preStart = lib.mkBefore ''
        for secret in jwt-secret storage-key; do
          if [ ! -s ${state}/$secret ]; then
            ${lib.getExe pkgs.openssl} rand -hex 32 > ${state}/$secret
          fi
        done
      '';

      services.caddy = {
        extraConfig = ''
          (authelia) {
            forward_auth 127.0.0.1:9091 {
              uri /api/authz/forward-auth
              copy_headers Remote-User Remote-Groups Remote-Email Remote-Name
            }
          }
        '';
        virtualHosts."auth.home.druce.dev" = {
          useACMEHost = "home.druce.dev";
          extraConfig = "reverse_proxy 127.0.0.1:9091";
        };
      };
    };
}
