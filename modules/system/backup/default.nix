{ ... }: {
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
    };

    config = lib.mkIf config.my.backup.restic.enable {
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
        };
      };
    };
  };
}
