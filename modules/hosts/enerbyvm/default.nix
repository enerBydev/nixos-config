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
      backup
      impermanence
    ];

    # QA del slice de observabilidad (#27): el stack corre aquí solo para
    # probarlo en la VM. El servidor real (enerbyservice) aún no existe.
    my.monitoring.enable = true;

    # Backup restic de QA (#30): repositorio local y contraseña fija de QA
    # creada por tmpfiles. Nunca usar esta contraseña fuera de la VM.
    my.backup.restic = {
      enable = true;
      repository = "/var/backup/restic-qa";
      passwordFile = "/var/lib/restic/qa-password";
      paths = [ "/var/lib/backup-test" ];
    };

    # Impermanence deshabilitado: la VM no tiene un subvolumen /persist.
    # Se importa el módulo para cubrir su evaluación, pero no se activa.
    my.impermanence.enable = false;

    # Contraseña QA (documentada en el runbook) y datos de prueba del restore.
    systemd.tmpfiles.rules = [
      "d /var/lib/restic 0700 root root -"
      "f /var/lib/restic/qa-password 0600 root root - REDACTED_QA_RESTIC_PASSWORD"
      "d /var/lib/backup-test 0755 root root -"
      "f /var/lib/backup-test/known.txt 0644 root root - contenido-de-prueba-qa"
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
