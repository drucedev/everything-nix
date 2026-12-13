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
      disko = c.system.build.diskoScript.drvPath;
      secrets = mapAttrs (_: secret: baseNameOf secret.file) c.age.secrets;
      programs = filter (
        name:
        h.options.programs.${name} ? enable
        && (h.options.programs.${name}.enable.visible or true) == true
        && c.programs.${name}.enable == true
      ) (attrNames h.options.programs);
      etc = attrNames c.environment.etc;
      zshrcHash = builtins.hashString "sha256" c.environment.etc.zshrc.text;
      activationScripts = attrNames c.system.activationScripts;
      tmpfiles = c.systemd.tmpfiles.rules;
      ssh = c.services.openssh.settings;
      sudo = {
        inherit (c.security.sudo) enable execWheelOnly wheelNeedsPassword;
      };
      nixAccess = {
        inherit (c.nix.settings) trusted-users allowed-users;
      };
      nvidia =
        if builtins.elem "nvidia" c.services.xserver.videoDrivers then
          {
            inherit (c.hardware.nvidia) open;
            modesetting = c.hardware.nvidia.modesetting.enable;
            powerManagement = c.hardware.nvidia.powerManagement.enable;
          }
        else
          null;
      inherit (c.system) stateVersion;
      inherit (c.networking) hostName;
      inherit (c.time) timeZone;
      inherit (c.i18n) defaultLocale;
      boot = {
        inherit (c.boot) kernelParams kernelModules;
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
      sortedPackages = builtins.sort builtins.lessThan (packages c.environment.systemPackages);
      users = mapAttrs (_: u: {
        inherit (u)
          linger
          uid
          group
          extraGroups
          home
          isNormalUser
          ;
        shell = toString u.shell;
        authorizedKeys = map (builtins.hashString "sha256") u.openssh.authorizedKeys.keys;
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
