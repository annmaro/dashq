{
  description = "dashq - lightweight, modular Quickshell desktop shell for Wayland";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      forEachLinuxSystem =
        fn:
        nixpkgs.lib.genAttrs [ "aarch64-linux" "x86_64-linux" ] (
          system: fn system nixpkgs.legacyPackages.${system}
        );

      mkDashqPkgs = pkgs: {
        dashq = pkgs.callPackage ./nix/package.nix { };
      };

      mkModuleWithDashqPkgs =
        modulePath:
        args@{ pkgs, ... }:
        {
          imports = [
            (import modulePath (args // { dashqPkgs = mkDashqPkgs pkgs; }))
          ];
        };
    in
    {
      packages = forEachLinuxSystem (
        system: pkgs:
        let
          dashqPkgs = mkDashqPkgs pkgs;
        in
        {
          inherit (dashqPkgs) dashq;
          default = dashqPkgs.dashq;
        }
      );

      lib = {
        inherit mkDashqPkgs;
      };

      homeModules = {
        dashq = mkModuleWithDashqPkgs ./nix/home.nix;
        default = self.homeModules.dashq;
      };

      devShells = forEachLinuxSystem (
        system: pkgs: {
          default = pkgs.mkShell {
            packages = with pkgs; [
              quickshell
              kdePackages.qtdeclarative
              python3
              jq
              nil
              nixd
            ];
          };
        }
      );
    };
}
