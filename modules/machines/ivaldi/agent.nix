{ ... }:

{
  config.nixos.ivaldi =
    { config, pkgs, ... }:
    {
      users.groups.agent = { };
      users.users.agent = {
        isNormalUser = true;
        uid = 1001;
        description = "T3 Code and coding agents";
        group = "agent";
        linger = true;
        shell = pkgs.bashInteractive;
      };

      assertions = [
        {
          assertion =
            config.programs.nix-ld.enable
            && config.programs.direnv.enable
            && config.programs.direnv.nix-direnv.enable;
          message = "Ivaldi's agent needs the development feature for headless Chrome and dev shells.";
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
        mesa
        alsa-lib
        expat
        fontconfig
      ];
      fonts.packages = [ pkgs.dejavu_fonts ];

      systemd.user.extraConfig = ''
        DefaultEnvironment=PATH=/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin NIX_LD=/run/current-system/sw/share/nix-ld/lib/ld.so NIX_LD_LIBRARY_PATH=/run/current-system/sw/share/nix-ld/lib
        DefaultOOMScoreAdjust=200
      '';

      systemd.user.services.t3code = {
        overrideStrategy = "asDropin";
        serviceConfig = {
          Environment = [ "T3CODE_PORT=${toString config.fleet.t3codeAccess.port}" ];
          NoNewPrivileges = true;
          OOMScoreAdjust = -900;
        };
      };
    };
}
