{ ... }:

{
  perSystem =
    { inputs', ... }:
    let
      shellPkgs = inputs'.nixpkgs-unstable.legacyPackages;
    in
    {
      devShells.default = shellPkgs.mkShell {
        packages = [
          shellPkgs.nixd
          shellPkgs.nixfmt
        ];
      };
    };
}
