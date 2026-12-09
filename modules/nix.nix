{ ... }:

{
  config.nixos.base = {
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];

    nix.optimise.automatic = true;

    nix.settings.extra-substituters = [ "https://cache.numtide.com" ];
    nix.settings.extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];

    nix.extraOptions = ''
      !include /etc/nix/access-tokens.conf
    '';
  };
}
