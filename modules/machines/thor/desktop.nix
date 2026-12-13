{ ... }:

{
  config.nixos.thor =
    { ... }:
    {
      services.xserver.xkb = {
        layout = "us";
        variant = "";
      };

      programs.niri.enable = true;
      programs.xwayland.enable = true;
      programs.steam.enable = true;

      services.udisks2.enable = true;
      services.gvfs.enable = true;

      services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };
      security.rtkit.enable = true;
    };
}
