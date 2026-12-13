{
  inputs,
  config,
  lib,
  ...
}:

{
  options.nixos.profiles = lib.mkOption {
    type = lib.types.attrsOf lib.types.deferredModule;
    description = "NixOS role defaults selected by each machine.";
  };

  options.nixos.features = lib.mkOption {
    type = lib.types.attrsOf lib.types.deferredModule;
    description = "Opt-in NixOS capabilities selected by each machine.";
  };

  options.nixos.modules = lib.mkOption {
    type = lib.types.listOf lib.types.deferredModule;
    default = [ ];
    description = "Extra NixOS modules to include in every nixosSystem eval (e.g. disko, agenix).";
  };

  config.flake.nixosConfigurations.Thor = inputs.nixpkgs-unstable.lib.nixosSystem {
    modules = config.nixos.modules ++ [
      { nixpkgs.hostPlatform = "x86_64-linux"; }
      {
        imports = [
          config.nixos.base
          config.nixos.thor
          config.users.druce.account
        ];
      }
    ];
  };

  config.flake.nixosConfigurations.Ivaldi = inputs.nixpkgs.lib.nixosSystem {
    modules = config.nixos.modules ++ [
      { nixpkgs.hostPlatform = "x86_64-linux"; }
      {
        imports = [
          config.nixos.base
          config.nixos.ivaldi
          config.users.druce.account
        ];
      }
    ];
  };
}
