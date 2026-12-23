_: {
  flake.nixosModules.backup = { config, lib, ... }: {
    options.my.backup.restic = {
      enable = lib.mkEnableOption "backups locales con restic";

      repository = lib.mkOption {
        type = lib.types.str;
        default = "/var/backup/restic";
        description = "Repositorio restic (local o remoto).";
      };

      passwordFile = lib.mkOption {
        type = lib.types.str;
        default = "/var/lib/restic/password";
        description = "Archivo con la contraseña del repositorio restic.";
      };

      paths = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Rutas que respalda el job diario.";
      };

      offsite = {
        enable = lib.mkEnableOption "copia offsite con restic";

        repository = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Repositorio restic externo (sftp:, s3:, etc.).";
        };

        passwordFile = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/restic/offsite-password";
          description = "Archivo con la contraseña del repositorio offsite.";
        };
      };
    };

    config = lib.mkMerge [
      (lib.mkIf config.my.backup.restic.enable {
        # Un único job diario: init automático del repo, prune con retención
        # acotada y timer persistente (recupera la ejecución perdida al arrancar).
        services.restic.backups.daily = {
          inherit (config.my.backup.restic) repository passwordFile paths;
          initialize = true;
          pruneOpts = [
            "--keep-daily 7"
            "--keep-weekly 4"
          ];
          timerConfig = {
            OnCalendar = "daily";
            Persistent = true;
            RandomizedDelaySec = "10m";
          };
        };

        services.restic.backups.offsite = lib.mkIf config.my.backup.restic.offsite.enable {
          inherit (config.my.backup.restic) paths;
          repository = config.my.backup.restic.offsite.repository;
          passwordFile = config.my.backup.restic.offsite.passwordFile;
          initialize = true;
          pruneOpts = [
            "--keep-daily 7"
            "--keep-weekly 4"
          ];
          timerConfig = {
            OnCalendar = "daily";
            Persistent = true;
            RandomizedDelaySec = "10m";
          };
        };

      })
      {
        assertions = [
          {
            assertion =
              !config.my.backup.restic.offsite.enable || config.my.backup.restic.offsite.repository != "";
            message = "my.backup.restic.offsite.repository debe definirse si offsite está habilitado";
          }
          {
            assertion =
              !config.my.backup.restic.offsite.enable
              || lib.hasPrefix "/" config.my.backup.restic.offsite.passwordFile;
            message = "my.backup.restic.offsite.passwordFile debe ser una ruta absoluta";
          }
        ];
      }
    ];
  };
}
