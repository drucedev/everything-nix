{ ... }:

{
  config.nixos.base =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      service =
        name: files:
        let
          home = config.users.users.${name}.home;
          manifest = pkgs.writeText "dotfiles-${name}.json" (builtins.toJSON files);
        in
        lib.nameValuePair "fleet-dotfiles-${name}" {
          description = "Apply managed home files for ${name}";
          wantedBy = [ "multi-user.target" ];
          before = [
            "display-manager.service"
            "systemd-user-sessions.service"
          ];
          unitConfig.RequiresMountsFor = home;
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            User = name;
            WorkingDirectory = home;
            UMask = "0077";
            NoNewPrivileges = true;
            ExecStart = "${pkgs.python3}/bin/python3 -I -B ${../../scripts/dotfiles.py} . ${manifest}";
          };
        };
    in
    {
      systemd.services = lib.mapAttrs' service config.fleet.dotfiles.users;
    };
}
