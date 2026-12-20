{ nixpkgs }:

{
  meta = {
    nixpkgs = import nixpkgs {
      system = "x86_64-linux";
    };
  };

  zbox = {
    imports = [
      ./hosts/zbox/configuration.nix
    ];

    deployment = {
      allowLocalDeployment = true;
      targetHost = null;
    };
  };
}
