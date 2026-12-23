{ self, ... }: {
  flake.nixosModules.core = { ... }: {
    imports = with self.nixosModules; [
      user
      boot
      locale
      nix
      nixpkgs
    ];
  };
}
