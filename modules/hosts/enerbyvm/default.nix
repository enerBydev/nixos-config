{ self, inputs, ... }: {
  flake.nixosConfigurations.enerbyvm = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ../../../configuration.nix
      self.nixosModules.homeManager
    ];
  };
}
