{
  description = "Personal infrastructure";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
   };

    colmena = {
      url = "github:nix-community/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, disko, colmena, ... }: {
    nixosConfigurations.zbox = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      modules = [
        disko.nixosModules.disko
        ./hosts/zbox/configuration.nix
      ];
    };

    colmenaHive = colmena.lib.makeHive
      (import ./hive.nix { inherit nixpkgs; });
  };
}
