{
  description = "lu5je0's Kitty fork";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/release-26.11";
  inputs.nixpkgs-darwin.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";

  outputs =
    { self, nixpkgs, nixpkgs-darwin }:
    let
      src = self.outPath;
      version = builtins.concatStringsSep "." (
        builtins.match ".*version: Version = Version\\(([0-9]+), ([0-9]+), ([0-9]+)\\).*" (
          builtins.readFile ./kitty/constants.py
        )
      );
      buildKitty = pkgs: pkgs.kitty.overrideAttrs (old: {
        pname = "kitty-lu5je0";
        inherit src version;

        goModules =
          (pkgs.buildGo126Module {
            pname = "kitty-lu5je0-go-modules";
            inherit src version;
            vendorHash = "sha256-fur8v4/MaorI7oPgzAUOD3TLIu2dNi3zZY60dL1gUoY=";
          }).goModules;

        meta = old.meta // {
          homepage = "https://github.com/lu5je0/kitty";
        };
      });
      packagesFor =
        pkgs:
        let
          kitty = buildKitty pkgs;
        in
        {
          inherit kitty;
          default = kitty;
        };
    in
    {
      packages.x86_64-linux = packagesFor nixpkgs.legacyPackages.x86_64-linux;
      packages.aarch64-darwin = packagesFor nixpkgs-darwin.legacyPackages.aarch64-darwin;
    };
}
