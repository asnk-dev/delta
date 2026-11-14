{
  description = "Delta, Zed's AI coding assistant, packaged for Nix";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      systems = builtins.attrNames (lib.importJSON ./sources.json).systems;
      forAllSystems = lib.genAttrs systems;
      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfreePredicate = pkg: lib.getName pkg == "delta";
        };
    in
    {
      overlays.default = final: _prev: {
        zed-delta = final.callPackage ./package.nix { };
      };

      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          delta = pkgs.callPackage ./package.nix { };
        in
        {
          inherit delta;
          default = delta;
        }
      );

      apps = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
        in
        {
          update = {
            type = "app";
            meta.description = "Update Delta to the latest stable release";
            program = lib.getExe (
              pkgs.writeShellApplication {
                name = "update-delta";
                runtimeInputs = with pkgs; [
                  curl
                  jq
                  nix
                  coreutils
                ];
                text = builtins.readFile ./update.sh;
              }
            );
          };
        }
      );

      checks = forAllSystems (system: {
        inherit (self.packages.${system}) delta;
      });

      formatter = forAllSystems (system: (pkgsFor system).nixfmt);
    };
}
