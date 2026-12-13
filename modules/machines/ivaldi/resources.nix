{ ... }:

{
  config.nixos.ivaldi =
    { ... }:
    {
      systemd.user.units."init.scope" = {
        overrideStrategy = "asDropin";
        text = ''
          [Scope]
          MemoryLow=256M
        '';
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
