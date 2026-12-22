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
      packages
      monitoring
      monitoring-backup
    ];

    # QA del slice de observabilidad (#27): el stack corre aquí solo para
    # probarlo en la VM. El servidor real (enerbyservice) aún no existe.
    my.monitoring.enable = true;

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
