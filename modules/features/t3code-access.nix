{ ... }:

{
  config.nixos.features.t3codeAccess =
    { config, lib, ... }:
    let
      cfg = config.fleet.t3codeAccess;
    in
    {
      options.fleet.t3codeAccess = {
        lanInterface = lib.mkOption {
          type = lib.types.str;
          description = "LAN interface on which to allow T3 Code pairing.";
        };
        port = lib.mkOption {
          type = lib.types.port;
          default = 3773;
          description = "TCP port shared by the T3 Code runtime and firewall.";
        };
      };

      config = {
        networking.firewall.interfaces = {
          tailscale0.allowedTCPPorts = [ cfg.port ];
          ${cfg.lanInterface}.allowedTCPPorts = [ cfg.port ];
        };
      };
    };
}
