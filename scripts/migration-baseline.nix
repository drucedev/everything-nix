flake:
let
  inherit (builtins) attrNames filter mapAttrs;
  system = "x86_64-linux";
  packages = map (p: p.name);
  enabled = units: filter (name: units.${name}.enable) (attrNames units);
  host =
    _: h:
    let
      c = h.config;
    in
    {
      toplevel = c.system.build.toplevel.drvPath;
      inherit (c.system) stateVersion;
      inherit (c.networking) hostName;
      inherit (c.time) timeZone;
      inherit (c.i18n) defaultLocale;
      boot = {
        kernel = c.boot.kernelPackages.kernel.name;
        inherit (c.boot.loader.efi) canTouchEfiVariables;
        limine = c.boot.loader.limine.enable;
        systemdBoot = c.boot.loader.systemd-boot.enable;
        mounts = attrNames c.fileSystems;
      };
      firewall = {
        inherit (c.networking.firewall)
          enable
          allowedTCPPorts
          allowedUDPPorts
          trustedInterfaces
          ;
        interfaces = mapAttrs (_: i: {
          inherit (i)
            allowedTCPPorts
            allowedUDPPorts
            allowedTCPPortRanges
            allowedUDPPortRanges
            ;
        }) c.networking.firewall.interfaces;
      };
      systemPackages = packages c.environment.systemPackages;
      users = mapAttrs (_: u: {
        inherit (u)
          uid
          group
          extraGroups
          home
          isNormalUser
          ;
        packages = packages u.packages;
      }) c.users.users;
      groups = mapAttrs (_: g: { inherit (g) gid members; }) c.users.groups;
      services = enabled c.systemd.services;
      userServices = enabled c.systemd.user.services;
      inherit (c.services.displayManager) defaultSession;
      inherit (c.services.xserver) videoDrivers;
    };
in
{
  hosts = mapAttrs host flake.nixosConfigurations;
  checks = mapAttrs (_: d: d.drvPath) flake.checks.${system};
  devShells = mapAttrs (_: d: d.drvPath) flake.devShells.${system};
  formatter = flake.formatter.${system}.drvPath;
}
