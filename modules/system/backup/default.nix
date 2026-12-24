let
  # Placeholder público RFC 5737 para el repositorio offsite. En evaluación
  # pura (nix flake check) no hay entorno y builtins.getEnv devuelve "": se
  # define una sola vez para no duplicar la cadena.
  offsiteRepositoryPlaceholder = "sftp://backup@192.0.2.20/var/backups/restic";
in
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
          default =
            let
              env = builtins.getEnv "SDN_OFFSITE_REPOSITORY";
            in
            if env != "" then env else offsiteRepositoryPlaceholder;
          example = "sftp://backup@host/var/backups/restic";
          description = ''
            Repositorio restic externo (sftp:, s3:, etc.). El default es la
            variable de entorno SDN_OFFSITE_REPOSITORY si no está vacía; si
            no, el placeholder público RFC 5737
            ${offsiteRepositoryPlaceholder}. Para desplegar de verdad:
            exporta SDN_OFFSITE_REPOSITORY=<repo real> y usa
            nixos-rebuild --impure.
          '';
        };

        passwordFile = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/restic/offsite-password";
          description = "Archivo con la contraseña del repositorio offsite.";
        };

        sshKnownHosts = lib.mkOption {
          type = lib.types.listOf (
            lib.types.submodule {
              options = {
                hostNames = lib.mkOption {
                  type = lib.types.listOf lib.types.str;
                  description = "Nombres de host (o IPs) a los que aplica la clave.";
                };
                publicKey = lib.mkOption {
                  type = lib.types.str;
                  description = "Clave pública en formato known_hosts (\"<tipo> <base64>\").";
                };
              };
            }
          );
          default = [ ];
          description = ''
            Claves known_hosts del destino offsite. Cuando offsite está
            habilitado se traducen a programs.ssh.knownHosts, así el ssh de
            root (el servicio corre con User=root) las lee desde
            /etc/ssh/ssh_known_hosts. Vacío por defecto: no se mete ninguna
            clave real en el repo.
          '';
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
      (lib.mkIf config.my.backup.restic.offsite.enable {
        # El ssh del servicio corre como root y /root no persiste (impermanence):
        # la clave del destino va al known_hosts global. programs.ssh.knownHosts
        # ya genera /etc/ssh/ssh_known_hosts; no definir environment.etc a mano
        # (daría conflicto de definición).
        programs.ssh.knownHosts = lib.listToAttrs (
          lib.imap0 (idx: entry: {
            name = "restic-offsite-${toString idx}";
            value = {
              inherit (entry) hostNames publicKey;
            };
          }) config.my.backup.restic.offsite.sshKnownHosts
        );
      })
      {
        warnings =
          lib.optional
            (
              config.my.backup.restic.offsite.enable
              && config.my.backup.restic.offsite.repository == offsiteRepositoryPlaceholder
            )
            "my.backup.restic.offsite.repository usa el placeholder público ${offsiteRepositoryPlaceholder}; exporta SDN_OFFSITE_REPOSITORY y usa nixos-rebuild --impure para desplegar en el repositorio real.";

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
          {
            # El servicio offsite vive dentro del mkIf de restic.enable: sin
            # esta aserción se ignoraría en silencio.
            assertion = !config.my.backup.restic.offsite.enable || config.my.backup.restic.enable;
            message = "my.backup.restic.offsite.enable requiere my.backup.restic.enable = true";
          }
        ];
      }
    ];
  };
}
