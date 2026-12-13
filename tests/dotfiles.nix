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
      expected = {
        Ivaldi = [ ];
        Thor = [
          ".config/btop/themes/catppuccin_mocha.theme"
          ".config/fastfetch/config.jsonc"
          ".config/starship.toml"
        ];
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
    assert !(host.config.fleet.dotfiles.users ? agent);
    assert !(host.config.systemd.services ? fleet-dotfiles-agent);
    assert builtins.attrNames actual == [ "druce" ];
    assert builtins.sort builtins.lessThan (map (f: f.target) actual.druce) == expected.${name};
    assert builtins.all (f: !f.writable && baseNameOf f.source == baseNameOf f.target) actual.druce;
    assert host.config.systemd.services.fleet-dotfiles-druce.serviceConfig.User == "druce";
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
