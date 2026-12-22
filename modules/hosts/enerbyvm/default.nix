{ self, inputs, ... }: {
  flake.nixosConfigurations.enerbyvm = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./_hardware-configuration.nix
      self.nixosModules.enerbyvmSystem
      self.nixosModules.cosmic
      self.nixosModules.homeManager
      self.nixosModules.core
      self.nixosModules.network
      self.nixosModules.sops
      { my.sops.enable = true; }
    ];
  };
}
