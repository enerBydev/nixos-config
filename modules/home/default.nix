{ self, inputs, ... }: {
  flake.nixosModules.homeManager = { ... }: {
    imports = [ inputs.home-manager.nixosModules.home-manager ];
    home-manager.useGlobalPkgs = true;
    home-manager.useUserPackages = true;
    home-manager.users.enerby = {
      imports = [ self.homeModules.enerby ];
    };
  };
}
