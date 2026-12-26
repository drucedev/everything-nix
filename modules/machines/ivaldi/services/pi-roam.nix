{ ... }:

let
  domain = "roam.home.druce.dev";
  port = 8799;
  hostAddress = "10.233.1.1";
  localAddress = "10.233.1.2";
  package = ../../../../packages/pi-roam/package.nix;
in
{
  config.perSystem =
    { pkgs, ... }:
    {
      packages.pi-roam = pkgs.callPackage package { };
    };

  config.nixos.ivaldi =
    { config, pkgs, ... }:
    let
      pi-roam = pkgs.callPackage package { };
      iptables = "${pkgs.iptables}/bin/iptables -w";
      # In mangle, since Tailscale accepts its port ahead of the NixOS firewall.
      blockHost = "PREROUTING -t mangle -i ve-roam -m addrtype --dst-type LOCAL -m conntrack --ctstate NEW -j DROP";
    in
    {
      containers.roam = {
        autoStart = true;
        privateUsers = "pick";
        privateNetwork = true;
        inherit hostAddress localAddress;

        config =
          { pkgs, ... }:
          {
            system.stateVersion = "26.05";
            time.timeZone = config.time.timeZone;

            networking = {
              useHostResolvConf = false;
              nameservers = [
                "9.9.9.9"
                "1.1.1.1"
              ];
              firewall.allowedTCPPorts = [ port ];
            };

            users.users.family = {
              isNormalUser = true;
              # On disk the files keep this number, and 1000 is druce on the host.
              uid = 2000;
            };

            environment.systemPackages = [
              pi-roam
            ]
            ++ (with pkgs; [
              curl
              fd
              file
              git
              jq
              poppler-utils
              python3
              ripgrep
              unzip
            ]);

            systemd.services.pi-roam = {
              wantedBy = [ "multi-user.target" ];
              path = [ "/run/current-system/sw" ];
              serviceConfig = {
                User = "family";
                WorkingDirectory = "~";
                ExecStart = "${pi-roam}/bin/pi-roam server --port ${toString port} --host 0.0.0.0 --public-host ${domain}";
                Restart = "on-failure";
                NoNewPrivileges = true;
                # Builds run on the host, outside the container's network limits.
                InaccessiblePaths = "/nix/var/nix/daemon-socket";
              };
            };
          };
      };

      systemd.services."container@roam" = {
        # Tied to the container, so a firewall reload never lifts it.
        preStart = "${iptables} -C ${blockHost} 2>/dev/null || ${iptables} -A ${blockHost}";
        postStop = "${iptables} -D ${blockHost}";
        serviceConfig = {
          IPAddressAllow = [
            hostAddress
            localAddress
          ];
          IPAddressDeny = [
            "10.0.0.0/8"
            "100.64.0.0/10"
            "169.254.0.0/16"
            "172.16.0.0/12"
            "192.168.0.0/16"
            "fc00::/7"
            "fe80::/10"
          ];
        };
      };

      networking = {
        nat = {
          enable = true;
          internalInterfaces = [ "ve-roam" ];
          externalInterface = "enp1s0";
        };
        networkmanager.unmanaged = [ "interface-name:ve-*" ];
      };

      services.caddy.virtualHosts.${domain} = {
        useACMEHost = "home.druce.dev";
        extraConfig = "reverse_proxy ${localAddress}:${toString port}";
      };

      services.homepage-dashboard.services = [
        {
          Family = [
            {
              "Pi Roam" = {
                href = "https://${domain}";
                icon = "mdi-robot-happy";
                description = "Family assistant";
              };
            }
          ];
        }
      ];
    };
}
