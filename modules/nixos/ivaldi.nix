{
  lib,
  ...
}:

{
  options.nixos.ivaldi = lib.mkOption {
    type = lib.types.deferredModule;
    default = { };
  };

  config.nixos.ivaldi =
    { pkgs, ... }:
    let
      thorKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPH75Me4yVpJkd6cB1LLGibTID5yHMLtPvCM9qgGtpM7 druce@thor";
    in
    {
      networking.hostName = "Ivaldi";
      system.stateVersion = "26.05";

      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      nix.gc = {
        automatic = true;
        options = "--delete-older-than 7d";
      };

      networking.networkmanager.enable = true;

      nix.settings.extra-trusted-public-keys = [
        "thor-1:Q18iQ9fEziCrIyCqjYrl9Am+PMj1zq96txG8OY4r+ak="
      ];

      time.timeZone = "Europe/Berlin";
      i18n.defaultLocale = "en_US.UTF-8";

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

      networking.firewall.interfaces.enp1s0.allowedTCPPorts = [
        22
        3773
      ];
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];

      systemd.user.extraConfig = ''
        DefaultEnvironment=PATH=/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin NIX_LD=/run/current-system/sw/share/nix-ld/lib/ld.so NIX_LD_LIBRARY_PATH=/run/current-system/sw/share/nix-ld/lib
        DefaultOOMScoreAdjust=200
      '';

      systemd.user.units."init.scope" = {
        overrideStrategy = "asDropin";
        text = ''
          [Scope]
          MemoryLow=256M
        '';
      };

      systemd.user.services.t3code = {
        overrideStrategy = "asDropin";
        serviceConfig = {
          Environment = [ "T3CODE_PORT=3773" ];
          NoNewPrivileges = true;
          OOMScoreAdjust = -900;
        };
      };

      systemd.slices.user.sliceConfig.MemoryLow = "2G";
      systemd.slices.system = {
        overrideStrategy = "asDropin";
        sliceConfig.MemoryLow = "512M";
      };
      systemd.slices."user-1001" = {
        overrideStrategy = "asDropin";
        sliceConfig.MemoryLow = "2G";
      };
      systemd.services."user@1001" = {
        overrideStrategy = "asDropin";
        serviceConfig = {
          MemoryLow = "2G";
          OOMScoreAdjust = -900;
        };
      };
      systemd.services.sshd.serviceConfig = {
        MemoryLow = "256M";
        OOMScoreAdjust = -900;
      };

      systemd.user.slices.app.sliceConfig.MemoryLow = "1536M";
    };
}
