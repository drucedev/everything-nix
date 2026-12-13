{ ... }:

{
  config.nixos.features.niriGreeter =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.fleet.niriGreeter.output = lib.mkOption {
        type = lib.types.str;
        description = "Niri output to focus and place the login window on.";
      };

      config = {
        services.displayManager.regreet = {
          enable = true;
          font = {
            package = pkgs.nerd-fonts.jetbrains-mono;
            name = "JetBrainsMono Nerd Font";
          };
          settings = {
            background = {
              path = ./catpuccin-stars.png;
              fit = "Cover";
            };
            GTK.application_prefer_dark_theme = true;
          };
          extraCss = ./greeter.css;
        };

        environment.etc."greetd/awww-greeter.png".source = ./catpuccin-stars.png;

        environment.etc."greetd/niri-greeter.kdl".text = ''
          spawn-at-startup "${lib.getExe pkgs.awww}" "img" "/etc/greetd/awww-greeter.png"
          spawn-at-startup "${lib.getExe pkgs.bash}" "-c" "${lib.getExe pkgs.regreet}; ${lib.getExe pkgs.niri} msg action quit --skip-confirmation"

          hotkey-overlay {
              skip-at-startup
          }

          window-rule {
              match app-id=r#"^apps\.regreet$"#
              open-on-output "${config.fleet.niriGreeter.output}"
          }

          output "${config.fleet.niriGreeter.output}" {
              focus-at-startup
          }
        '';

        services.greetd = {
          enable = true;
          settings.default_session = {
            user = "greeter";
            command = "${pkgs.dbus}/bin/dbus-run-session ${lib.getExe pkgs.niri} --config /etc/greetd/niri-greeter.kdl";
          };
        };
      };
    };
}
