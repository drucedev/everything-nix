{ lib, ... }:

{
  options.nixos.base = lib.mkOption {
    type = lib.types.deferredModule;
    default = { };
  };

  config.nixos.base =
    { pkgs, ... }:
    {
      programs.zsh.enable = true;

      environment.systemPackages = [
        (pkgs.writeShellApplication {
          name = "needs-reboot";
          runtimeInputs = [ pkgs.coreutils ];
          text = ''
            changed=()
            for part in kernel initrd kernel-modules; do
              if [ "$(readlink -f "/run/booted-system/$part")" != \
                "$(readlink -f "/run/current-system/$part")" ]; then
                changed+=("$part")
              fi
            done
            if ((''${#changed[@]})); then
              echo "$(uname -n): reboot needed (''${changed[*]} changed)"
            else
              echo "$(uname -n): no reboot needed"
            fi
          '';
        })
      ];
    };
}
