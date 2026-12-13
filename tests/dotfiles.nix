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
        ".config/nvim/lazy-lock.json"
        ".config/zed/settings.json"
      ];
      expected = {
        Ivaldi = [ ];
        Thor = writable ++ [
          ".config/nvim/init.lua"
          ".config/nvim/lua/config/autocmds.lua"
          ".config/nvim/lua/config/keymaps.lua"
          ".config/nvim/lua/config/lazy.lua"
          ".config/nvim/lua/config/options.lua"
          ".config/nvim/lua/plugins/colorscheme.lua"
          ".config/nvim/lua/plugins/mini.lua"
          ".config/zed/debug.json"
          ".config/btop/themes/catppuccin_mocha.theme"
          ".config/fastfetch/config.jsonc"
          ".config/starship.toml"
          ".config/zsh/.zprofile"
          ".config/zsh/.zshenv"
          ".config/zsh/.zshrc"
          ".config/zsh/alias.zsh"
          ".config/zsh/completion.zsh"
          ".config/zsh/env.zsh"
          ".config/zsh/history.zsh"
          ".config/zsh/linux.zsh"
          ".config/zsh/plugin.zsh"
          ".config/zsh/rebuild.zsh"
          ".config/zsh/tool.zsh"
          ".zshenv"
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
    assert
      builtins.sort builtins.lessThan (map (f: f.target) actual.druce)
      == builtins.sort builtins.lessThan expected.${name};
    assert builtins.all (
      f: f.writable == builtins.elem f.target writable && baseNameOf f.source == baseNameOf f.target
    ) actual.druce;
    assert builtins.all (
      f:
      if f.target == ".zshenv" then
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
