flake:
let
  file = target: {
    inherit target;
    source = ./dotfiles.py;
  };
  check =
    name: host:
    let
      actual = host.config.fleet.dotfiles.users;
      writable = [
        ".config/btop/btop.conf"
        ".config/cliamp/config.toml"
        ".config/gh/config.yml"
        ".config/mimeapps.list"
        ".config/user-dirs.dirs"
        ".config/user-dirs.locale"
        ".config/zed/settings.json"
      ];
      terminal = [
        ".zshenv"
        ".config/btop/btop.conf"
        ".config/btop/themes/catppuccin_mocha.theme"
        ".config/fastfetch/config.jsonc"
        ".config/gh/config.yml"
        ".config/starship.toml"
        ".config/nvim/init.lua"
        ".config/zsh/.zprofile"
        ".config/zsh/.zshenv"
        ".config/zsh/.zshrc"
        ".config/zsh/alias.zsh"
        ".config/zsh/completion.zsh"
        ".config/zsh/env.zsh"
        ".config/zsh/history.zsh"
        ".config/zsh/linux.zsh"
        ".config/zsh/plugin.zsh"
        ".config/zsh/tool.zsh"
      ];
      desktop = [
        ".config/cliamp/config.toml"
        ".config/environment.d/android.conf"
        ".config/ghostty/config"
        ".config/mimeapps.list"
        ".config/swaylock/config"
        ".config/user-dirs.dirs"
        ".config/user-dirs.locale"
        ".config/zed/debug.json"
        ".config/zed/settings.json"
        ".config/zsh/rebuild.zsh"
        ".config/niri/config.kdl"
        ".config/niri/cfg/animation.kdl"
        ".config/niri/cfg/autostart.kdl"
        ".config/niri/cfg/display.kdl"
        ".config/niri/cfg/input.kdl"
        ".config/niri/cfg/keybinds.kdl"
        ".config/niri/cfg/layout.kdl"
        ".config/niri/cfg/misc.kdl"
        ".config/niri/cfg/rules.kdl"
        ".config/hypr/hyprland.lua"
        ".config/hypr/display.lua"
        ".local/bin/awww-start"
        ".local/share/applications/cliamp.desktop"
        ".local/share/applications/pi-roam.desktop"
        ".local/share/applications/x.desktop"
        ".local/share/applications/zenmoney.desktop"
        ".local/share/icons/hicolor/256x256/apps/zenmoney.png"
        ".local/share/icons/hicolor/scalable/apps/cliamp.svg"
        ".local/share/icons/hicolor/scalable/apps/pi-roam.svg"
        ".local/share/icons/hicolor/scalable/apps/x.svg"
      ];
      expected = {
        Ivaldi = terminal;
        Thor = terminal ++ desktop;
      };
      extend =
        users:
        (host.extendModules {
          modules = [ ({ lib, ... }: { fleet.dotfiles.users = lib.mkForce users; }) ];
        }).config;
      rejected =
        users: message: builtins.any (a: !a.assertion && a.message == message) (extend users).assertions;
      invalid = files: rejected { druce = files; };
      unsafe = path: invalid [ (file path) ] "Unsafe or reserved dotfile destination for druce";
      overlaps =
        path: invalid [ (file "a") (file path) ] "Duplicate or overlapping dotfile destinations for druce";
      valid = extend {
        druce = [
          (file ".config/app/config")
          ((file "lock") // { writable = true; })
        ];
      };
      service = valid.systemd.services.fleet-dotfiles-druce.serviceConfig;
    in
    assert builtins.attrNames actual == [ "druce" ];
    assert
      builtins.sort builtins.lessThan (map (f: f.target) actual.druce)
      == builtins.sort builtins.lessThan expected.${name};
    assert builtins.all (
      f:
      f.writable == builtins.elem f.target writable
      && (
        baseNameOf f.source == baseNameOf f.target
        || f.target == ".config/niri/cfg/display.kdl"
        || f.target == ".config/hypr/display.lua"
      )
    ) actual.druce;
    assert builtins.all (
      f:
      if f.target == ".config/niri/cfg/display.kdl" then
        builtins.readFile f.source == builtins.readFile ../dotfiles/niri/outputs/thor.kdl
      else if f.target == ".config/hypr/display.lua" then
        builtins.readFile f.source == builtins.readFile ../dotfiles/hypr/outputs/thor.lua
      else if f.target == ".config/ghostty/config" then
        builtins.readFile f.source == builtins.readFile ../dotfiles/ghostty/config
      else if f.target == ".config/swaylock/config" then
        builtins.readFile f.source == builtins.readFile ../dotfiles/swaylock/config
      else if f.target == ".zshenv" then
        builtins.readFile f.source == builtins.readFile ../dotfiles/zsh/bootstrap/.zshenv
      else if f.target == ".config/zsh/.zshenv" then
        builtins.readFile f.source == builtins.readFile ../dotfiles/zsh/common/.zshenv
      else
        true
    ) actual.druce;
    assert host.config.systemd.services.fleet-dotfiles-druce.serviceConfig.User == "druce";
    assert
      name != "Thor"
      || invalid [
        (file ".config/zsh/rebuild.zsh")
      ] "Druce's rebuild aliases require the managed Zsh startup file (zshFiles).";
    assert
      name != "Thor"
      || invalid [
        (file ".config/niri/config.kdl")
      ] "Druce's Niri files include .config/niri/cfg/display.kdl; the machine must supply it.";
    assert
      name != "Thor"
      || invalid [
        (file ".config/hypr/hyprland.lua")
      ] "Druce's Hyprland files require .config/hypr/display.lua; the machine must supply it.";
    assert overlaps "a" && overlaps "a/b";
    assert builtins.all unsafe [
      ""
      "/etc/a"
      "../a"
      "a//b"
      "./a"
      ".local/state/everything-nix"
      ".config/quickshell/bilskirnir/config"
      ".pi/agent/themes/catppuccin-mocha.json"
    ];
    assert rejected { root = [ (file "a") ]; } "Dotfiles require a declared normal user: root";
    assert invalid [
      {
        target = "dir";
        source = ./.;
      }
    ] "Dotfile sources must be regular files for druce";
    assert builtins.elem "systemd-user-sessions.service"
      valid.systemd.services.fleet-dotfiles-druce.before;
    assert service.User == "druce" && service.WorkingDirectory == valid.users.users.druce.home;
    assert (extend { druce = [ ]; }).systemd.services ? fleet-dotfiles-druce;
    valid.system.build.toplevel.drvPath;
in
builtins.mapAttrs check flake.nixosConfigurations
