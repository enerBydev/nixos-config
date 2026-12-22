{ self, inputs, ... }: {
  # Agregador con toda la configuración del host. Lo consumen tanto la
  # definición real del host como los VM tests (más la config de hardware).
  flake.nixosModules.enerbyvm = { lib, ... }: {
    imports = with self.nixosModules; [
      enerbyvmSystem
      homeManager
      core
      network
      cache
      sops
      cosmic
      printing
      audio
      fonts
      firefox
      bash
      packages
    ];

    my.sops.enable = true;
    # El servidor Attic vivirá en enerbyservice, que aún no existe.
    my.cache.attic.enable = lib.mkDefault false;
  };

  flake.nixosConfigurations.enerbyvm = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./_hardware-configuration.nix
      self.nixosModules.enerbyvm
    ];
  };
}
