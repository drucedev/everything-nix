{ ... }:

{
  config.nixos.ivaldi =
    { pkgs, ... }:
    {
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };

      programs.nix-ld.enable = true;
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
          Environment = [ "T3CODE_PORT=3773" ];
          NoNewPrivileges = true;
          OOMScoreAdjust = -900;
        };
      };
    };
}
