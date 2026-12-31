{ ... }:

{
  config.users.druce.desktopSessionFiles =
    { ... }:
    let
      files = ../../../dotfiles;
      launchers = [
        "applications/cliamp.desktop"
        "applications/pi-roam.desktop"
        "applications/x.desktop"
        "applications/zenmoney.desktop"
        "icons/hicolor/256x256/apps/zenmoney.png"
        "icons/hicolor/scalable/apps/cliamp.svg"
        "icons/hicolor/scalable/apps/pi-roam.svg"
        "icons/hicolor/scalable/apps/x.svg"
      ];
      xdg = [
        "mimeapps.list"
        "user-dirs.dirs"
        "user-dirs.locale"
      ];
    in
    {
      fleet.dotfiles.users.druce = [
        {
          target = ".config/ghostty/config";
          source = files + "/ghostty/config";
        }
        {
          target = ".config/swaylock/config";
          source = files + "/swaylock/config";
        }
        {
          target = ".config/environment.d/android.conf";
          source = files + "/environment.d/android.conf";
        }
        {
          target = ".local/bin/awww-start";
          source = files + "/awww/awww-start";
        }
      ]
      ++ map (path: {
        target = ".local/share/${path}";
        source = files + "/launchers/${path}";
      }) launchers
      ++ map (name: {
        target = ".config/${name}";
        source = files + "/xdg/${name}";
        writable = true;
      }) xdg;
    };
}
