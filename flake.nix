{
  description = "nixpkgs-extra km";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  nixConfig = {
    extra-substituters = [ "https://cerebre.cachix.org" ];
    extra-trusted-public-keys = [ "cerebre.cachix.org-1:BaUHZ8t0vpa0AXTStUWbaGHBv92Phc2lBC3CJlC5erM=" ];
  };

  outputs =
    { self, nixpkgs, ... }:
    let
      forAllSystems =
        function:
        nixpkgs.lib.genAttrs [
          "x86_64-linux"
          "aarch64-linux"
          "aarch64-darwin"
        ] (system: function nixpkgs.legacyPackages.${system});
    in
    {
      overlays.default = final: prev: {
        extra = self.packages.${prev.stdenv.hostPlatform.system} // {
          combineDotnetPackages = import ./pkgs/dotnet/combine-packages.nix {
            inherit (prev) dotnetCorePackages;
          };
        };
      };

      packages = forAllSystems (
        pkgs:
        let
          dotnet-sdks = pkgs.callPackages ./pkgs/dotnet { };
          scripts = import ./pkgs/scripts { inherit pkgs; };
          getLatestFor =
            kind: v: attr:
            let
              lib = pkgs.lib;
              prefix = "${kind}_${v}_";
              # match on attr names, not `.version`, so unrelated (e.g. EOL-warning) packages aren't forced
              # compare as versions: alphabetically 10_0_9 would sort after 10_0_16
              toVersion = name: builtins.replaceStrings [ "_" ] [ "." ] (lib.removePrefix "${kind}_" name);
              latestKey = lib.last (
                lib.sort (a: b: lib.versionOlder (toVersion a) (toVersion b)) (
                  builtins.filter (lib.hasPrefix prefix) (builtins.attrNames attr)
                )
              );
            in
            attr.${latestKey};
        in
        dotnet-sdks
        // scripts
        // {
          dotnet-sdk_10 = getLatestFor "dotnet-sdk" "10" dotnet-sdks;
          dotnet-sdk_11 = getLatestFor "dotnet-sdk" "11" dotnet-sdks;
          dotnet-runtime_10 = getLatestFor "dotnet-runtime" "10" dotnet-sdks;
          dotnet-runtime_11 = getLatestFor "dotnet-runtime" "11" dotnet-sdks;
          dotnet-aspnetcore_10 = getLatestFor "dotnet-aspnetcore" "10" dotnet-sdks;
          dotnet-aspnetcore_11 = getLatestFor "dotnet-aspnetcore" "11" dotnet-sdks;
          dotnet-update = (pkgs.callPackage ./pkgs/dotnet/dotnet-update.nix { inherit nixpkgs; });

          # to cache it
          terraform =
            (import nixpkgs {
              inherit (pkgs.stdenv.hostPlatform) system;
              config.allowUnfree = true;
            }).terraform;
        }
      );

      checks = self.packages;

      apps = forAllSystems (pkgs: {
        dotnet-update = {
          type = "app";
          program = "${pkgs.lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.dotnet-update}";
          meta = {
            description = "Add nix definitions for the latest active dotnet SDK releases";
          };
        };
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          name = "pkgs-extra";

          packages = with pkgs; [
            curl
            jq
            nix
          ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
