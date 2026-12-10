{
  description = "im farther than david and cooler than nate";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Luciole file manager (Noctalia). No nixpkgs.follows, so the noctalia.cachix.org cache hits.
    luciole.url = "github:noctalia-dev/luciole";
    tas = {
      url = "github:brysenPfingsten/tutor_appointment_filler";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      commonModules = [
        {
          nixpkgs.config.allowUnfree = true;
        }
        home-manager.nixosModules.home-manager
      ];

      mkHome = homeFile: {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.extraSpecialArgs = { inherit inputs; };
        home-manager.sharedModules = [
        ];
        home-manager.users.wyatta = { ... }: {
          imports = [ homeFile ];
        };
      };
    in
    {
      nixosConfigurations.caesar = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = commonModules ++ [
          ./configuration.nix
          inputs.luciole.nixosModules.default
          (mkHome ./home.nix)
        ];
      };
    };
}
