{ ... }:

{
  config.nixos.ivaldi =
    { config, pkgs, ... }:
    let
      port = 3773;
    in
    {
      users.users.druce = {
        uid = 1000;
        linger = true;
      };

      assertions = [
        {
          assertion =
            config.programs.nix-ld.enable
            && config.programs.direnv.enable
            && config.programs.direnv.nix-direnv.enable;
          message = "T3 Code on Ivaldi needs the development feature for headless Chrome and dev shells.";
        }
      ];

      programs.nix-ld.libraries = with pkgs; [
        nss
        nspr
        glib
        atk
        at-spi2-atk
        at-spi2-core
        dbus
        libx11
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxrandr
        libxcb
        libxkbcommon
        libgbm
        alsa-lib
        expat
        fontconfig
      ];
      fonts.packages = [ pkgs.dejavu_fonts ];

      systemd.user.extraConfig = "DefaultOOMScoreAdjust=200";

      systemd.user.services.t3code = {
        overrideStrategy = "asDropin";
        environment = {
          T3CODE_HOST = "127.0.0.1";
          T3CODE_PORT = toString port;
          inherit (config.environment.variables) NIX_LD NIX_LD_LIBRARY_PATH;
        };
        serviceConfig = {
          NoNewPrivileges = true;
          OOMScoreAdjust = -900;
        };
      };

      services.caddy.virtualHosts."t3.home.druce.dev" = {
        useACMEHost = "home.druce.dev";
        extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
      };

      services.homepage-dashboard.services = [
        {
          Development = [
            {
              "T3 Code" = {
                href = "https://t3.home.druce.dev";
                icon = "mdi-robot";
                description = "Coding agents";
              };
            }
          ];
        }
      ];
    };
}
