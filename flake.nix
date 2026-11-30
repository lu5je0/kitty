{
  description = "lu5je0's Kitty fork";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/release-26.11";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      src = self.outPath;
      version = builtins.concatStringsSep "." (
        builtins.match ".*version: Version = Version\\(([0-9]+), ([0-9]+), ([0-9]+)\\).*" (
          builtins.readFile ./kitty/constants.py
        )
      );
      kitty = pkgs.kitty.overrideAttrs (old: {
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
    in
    {
      packages.${system} = { inherit kitty; default = kitty; };
    };
}
