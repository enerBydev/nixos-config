{ self, inputs, ... }: {
  # VPS de servicios: hardware de plantilla + perfil de servidor.
  # El perfil no fija identidad ni disco de arranque (ver
  # docs/public/architecture.md), así que el host los declara.
  flake.nixosConfigurations.enerbyservice = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./_hardware-configuration.nix
      self.nixosModules.server
      inputs.comin.nixosModules.comin
      {
        my.networking.hostName = "enerbyservice";
        services.comin.enable = true;
        services.comin.hostname = "enerbyservice";
        services.comin.repositoryType = "flake";
        services.comin.repositorySubdir = ".";
        services.comin.systemAttr = null;
        services.comin.package = inputs.comin.packages.x86_64-linux.comin;

        # Se fija al crear el host y no se cambia a la ligera: condiciona
        # las migraciones de estado de NixOS (ver las release notes antes
        # de tocarlo).
        system.stateVersion = "26.11";

        # VPS en la nube: el disco arranca en UEFI y no hay BIOS que
        # instalar. "nodev" es el valor por defecto de NixOS para
        # boot.loader.grub.device: evita que un despliegue accidental
        # escriba GRUB en el MBR de /dev/sda. La instalación real debe
        # generar el hardware con nixos-facter/disko y configurar EFI
        # (systemd-boot o grub con efiSupport).
        my.boot.grubDevice = "nodev";

        # Attic de producción (#49c): PostgreSQL + S3 compatible. El server
        # profile ya importa el módulo atticd. Endpoint, bucket y región son
        # PLACEHOLDERS documentados: sustitúyelos por los reales antes de
        # desplegar (runbook binary-cache). Las credenciales solo se
        # referencian por ruta: un EnvironmentFile fuera del store
        # (sops/gestor de secretos) con AWS_ACCESS_KEY_ID y
        # AWS_SECRET_ACCESS_KEY. La contraseña de PostgreSQL tampoco va aquí:
        # llega en runtime con ATTIC_SERVER_DATABASE_URL.
        my.atticd = {
          enable = true;
          database = "postgresql";
          databaseUrl = "postgresql://attic@db.invalid:5432/attic";
          storage = "s3";
          s3 = {
            endpoint = "https://s3.invalid";
            bucket = "attic-enerbyservice-placeholder";
            region = "us-east-1";
            credentialsFile = "/run/secrets/atticd-s3.env";
          };
        };
      }
    ];
  };
}
