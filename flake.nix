{
  description = "Linter, dead-code finder, and static analyzer for Blood workspaces";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    blood-nix = {
      url = "github:grisetio/blood-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      blood-nix,
    }:
    let
      inherit (nixpkgs) lib;
      manifest = builtins.readFile ./package.blood;
      versionMatch = builtins.match ".*\n    version: \"([^\"]+)\".*" manifest;
      version =
        if versionMatch != null then
          builtins.head versionMatch
        else
          throw "flake.nix: could not read version from package.blood";

      systems = builtins.attrNames blood-nix.packages;
      forAllSystems = lib.genAttrs systems;

      mkBandage =
        system:
        blood-nix.lib.${system}.buildBloodPackage {
          pname = "bandage";
          inherit version;
          src = ./.;
          # Skip serial `blood test` (~13 min) during package builds;
          # `checks.<system>.tests` runs the parallel suite via `tools/ci-test`.
          doCheck = false;
          doLint = true;
          preCheck = ''
            blood check
          '';
          doInstallCheck = true;
          installCheckPhase = ''
            runHook preInstallCheck
            "$out/bin/bandage" --version
            "$out/bin/bandage" --fail-on warn
            runHook postInstallCheck
          '';
          meta = {
            description = "Linter, dead-code finder, and static analyzer for Blood workspaces";
            homepage = "https://github.com/anveld-dev/bandage";
            license = lib.licenses.mit;
            mainProgram = "bandage";
          };
        };

      mkTests =
        system:
        (mkBandage system).overrideAttrs (old: {
          name = "bandage-${version}-tests";
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
            nixpkgs.legacyPackages.${system}.python3
          ];
          dontBuild = true;
          doCheck = true;
          doInstallCheck = false;
          checkPhase = ''
            runHook preCheck
            blood check
            blood lint
            python3 tools/ci-test
            runHook postCheck
          '';
          installPhase = ''
            runHook preInstall
            touch "$out"
            runHook postInstall
          '';
        });
    in
    {
      packages = forAllSystems (
        system:
        let
          bandage = mkBandage system;
        in
        {
          inherit bandage;
          default = bandage;
        }
      );

      apps = forAllSystems (
        system:
        let
          bandage = {
            type = "app";
            program = lib.getExe self.packages.${system}.bandage;
            meta.description = "Run Bandage on a Blood workspace";
          };
        in
        {
          inherit bandage;
          default = bandage;
        }
      );

      overlays.default = final: _prev: {
        bandage = self.packages.${final.stdenv.hostPlatform.system}.bandage;
      };

      checks = forAllSystems (system: {
        inherit (self.packages.${system}) bandage;
        tests = mkTests system;
      });

      devShells = forAllSystems (system: {
        default = blood-nix.lib.${system}.mkDevShell {
          src = ./.;
          packages = [ nixpkgs.legacyPackages.${system}.python3 ];
        };
      });
    };
}
