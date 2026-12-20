{
  description = "Personal infrastructure";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    colmena = {
      url = "github:nix-community/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, colmena, ... }: {
    nixosConfigurations.zbox = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      modules = [
        ./hosts/zbox/configuration.nix
      ];
    };

    colmenaHive = colmena.lib.makeHive
      (import ./hive.nix { inherit nixpkgs; });
  };
}
