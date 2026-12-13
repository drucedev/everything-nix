{ ... }:

{
  config.nixos.base =
    { config, lib, ... }:
    let
      inherit (lib) mkOption types;
      file = types.submodule {
        options = {
          target = mkOption {
            type = types.str;
            description = "File path relative to the account's home directory.";
          };
          source = mkOption {
            type = types.path;
            description = "Native configuration file tracked in the flake.";
          };
          writable = mkOption {
            type = types.bool;
            default = false;
            description = "Seed a writable copy once instead of maintaining a store link.";
          };
        };
      };
      reserved = [
        ".local/state/everything-nix"
        ".config/quickshell/bilskirnir"
        ".local/share/agent-settings"
        ".local/bin/apply-agent-settings"
        ".pi/agent/themes/catppuccin-mocha.json"
      ];
      overlaps = a: b: a == b || lib.hasPrefix "${a}/" b || lib.hasPrefix "${b}/" a;
      valid =
        path:
        lib.all (
          part:
          !builtins.elem part [
            ""
            "."
            ".."
          ]
        ) (lib.splitString "/" path)
        && !lib.any (overlaps path) reserved;
      checks =
        name: files:
        let
          targets = map (f: f.target) files;
        in
        [
          {
            assertion = config.users.users.${name}.isNormalUser or false;
            message = "Dotfiles require a declared normal user: ${name}";
          }
          {
            assertion = lib.all valid targets;
            message = "Unsafe or reserved dotfile destination for ${name}";
          }
          {
            assertion = lib.all (
              f: builtins.isPath f.source && builtins.readFileType f.source == "regular"
            ) files;
            message = "Dotfile sources must be regular files for ${name}";
          }
          {
            assertion = lib.all (path: lib.count (overlaps path) targets == 1) targets;
            message = "Duplicate or overlapping dotfile destinations for ${name}";
          }
        ];
    in
    {
      options.fleet.dotfiles.users = mkOption {
        type = types.attrsOf (types.listOf file);
        default = { };
        description = "Per-account files. Use an empty list to retire managed links.";
      };

      config.assertions = lib.concatLists (lib.mapAttrsToList checks config.fleet.dotfiles.users);
    };
}
