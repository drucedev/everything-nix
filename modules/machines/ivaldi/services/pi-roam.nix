{ ... }:

let
  domain = "roam.home.druce.dev";
  port = 8799;
  hostAddress = "10.233.1.1";
  localAddress = "10.233.1.2";
  router = "192.168.1.1";
  package = ../../../../packages/pi-roam/package.nix;

  module =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      pi-roam = pkgs.callPackage package { };
      iptables = "${pkgs.iptables}/bin/iptables -w";
      # In mangle, since Tailscale accepts its port ahead of the NixOS firewall.
      blockRules = map (match: "PREROUTING -t mangle -i ve-roam ${match} -j DROP") [
        "-m addrtype --dst-type LOCAL -m conntrack --ctstate NEW"
        # IPAddressAllow cannot limit the router to DNS.
        "-d ${router} -m conntrack ! --ctorigdstport 53"
      ];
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
              nameservers = [ router ];
              firewall.allowedTCPPorts = [ port ];
            };

            users.users.admin = {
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
              # Pi Roam installs the plugins' repository with npm.
              nodejs
              poppler-utils
              python3
              ripgrep
              unzip
            ]);

            programs.ssh.knownHosts."github.com".publicKey =
              "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

            systemd.services.pi-roam = {
              wantedBy = [ "multi-user.target" ];
              path = [ "/run/current-system/sw" ];
              preStart = ''
                mkdir -p ~/.config/pi/server/default
                ln -sfn ${./pi-roam.json} ~/.config/pi/server/default/pi.json
                if [ ! -e ~/.ssh/id_ed25519 ]; then
                  install -d -m 700 ~/.ssh
                  ssh-keygen -q -t ed25519 -N "" -C pi-roam -f ~/.ssh/id_ed25519
                fi
              '';
              serviceConfig = {
                User = "admin";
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
        preStart = lib.concatMapStringsSep "\n" (
          rule: "${iptables} -C ${rule} 2>/dev/null || ${iptables} -A ${rule}"
        ) blockRules;
        postStop = lib.concatMapStringsSep "\n" (rule: "${iptables} -D ${rule}") blockRules;
        serviceConfig = {
          IPAddressAllow = [
            hostAddress
            localAddress
            router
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

      systemd.services.pi-roam-backup = {
        description = "Back up Pi Roam's data";
        startAt = "04:00";
        path = [
          pkgs.gnutar
          pkgs.zstd
        ];
        serviceConfig = {
          Type = "oneshot";
          StateDirectory = "pi-roam-backup";
          StateDirectoryMode = "0700";
          WorkingDirectory = "%S/pi-roam-backup";
          UMask = "0077";
          # Stopped, so that its databases are copied whole.
          ExecStartPre = "${pkgs.systemd}/bin/systemctl -M roam stop pi-roam";
          ExecStopPost = "${pkgs.systemd}/bin/systemctl -M roam start pi-roam";
        };
        script = ''
          tar --zstd --numeric-owner -cf partial -C /var/lib/nixos-containers/roam/home admin
          mv partial "$(date +%Y-%m-%dT%H-%M-%S).tar.zst"
          ls ./*.tar.zst | head -n -7 | xargs -r rm --
        '';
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
in
{
  config.perSystem =
    { pkgs, ... }:
    {
      packages.pi-roam = pkgs.callPackage package { };
      checks.pi-roam-vm = pkgs.testers.runNixOSTest (import ../../../../tests/pi-roam-vm.nix module);
    };

  config.nixos.ivaldi = module;
}
