{ ... }:

{
  config.nixos.profiles.workstation =
    { ... }:
    {
      services.xserver.xkb = {
        layout = "us";
        variant = "";
      };

      hardware.graphics.enable = true;
      fonts.enableDefaultPackages = true;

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
