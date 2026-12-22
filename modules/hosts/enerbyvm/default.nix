{ self, inputs, ... }: {
  flake.nixosConfigurations.enerbyvm = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./_hardware-configuration.nix
      self.nixosModules.enerbyvmSystem
      self.nixosModules.printing
      self.nixosModules.audio
      self.nixosModules.fonts
      self.nixosModules.firefox
      self.nixosModules.bash
      self.nixosModules.packages
      self.nixosModules.cosmic
      self.nixosModules.homeManager
      self.nixosModules.core
      self.nixosModules.network
      self.nixosModules.sops
      { my.sops.enable = true; }
    ];
  };
}
