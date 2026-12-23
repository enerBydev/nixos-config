_: {
  flake.nixosModules.atticd =
    {
      config,
      lib,
      options,
      ...
    }:
    let
      cfg = config.my.atticd;
      # Secreto HS256 del servidor: sops en los hosts reales, ruta de
      # runtime en los tests (sin clave age).
      serverEnvFile =
        if config.my.sops.enable then config.sops.secrets.atticd-env.path else "/run/secrets/atticd.env";
    in
    {
      options.my.atticd = {
        enable = lib.mkEnableOption "servidor Attic (caché binaria)";
        cacheName = lib.mkOption {
          type = lib.types.str;
          default = "enerby";
          description = "Nombre de la caché de Attic.";
        };
        publicKey = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "enerby:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          description = ''
            Clave pública de la caché (<nombre>:<base64>). La imprime
            "attic cache info <caché>" y la genera el servidor al crear la
            caché, así que no puede declararse de antemano. Mientras esté
            vacía, el cliente (my.cache.attic) no se activa.
          '';
        };
        tokenFile = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/attic/token";
          description = ''
            Fichero con el token de escritura del cliente. Se genera tras el
            despliegue con atticd-atticadm (ver runbook binary-cache) y nunca
            entra en el store.
          '';
        };
        database = lib.mkOption {
          type = lib.types.enum [
            "sqlite"
            "postgresql"
          ];
          default = "sqlite";
          description = ''
            Base de datos del servidor. SQLite es el default (QA, un nodo);
            PostgreSQL es lo recomendado en producción.
          '';
        };
        databaseUrl = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "postgresql://attic@127.0.0.1/attic";
          description = ''
            URL de conexión cuando database = "postgresql". No escribas la
            contraseña aquí (acabaría en el store): el servidor la acepta en
            runtime con ATTIC_SERVER_DATABASE_URL desde el environmentFile.
          '';
        };
        storage = lib.mkOption {
          type = lib.types.enum [
            "local"
            "s3"
          ];
          default = "local";
          description = ''
            Almacenamiento de los NAR: disco local (QA) o S3 compatible
            (producción).
          '';
        };
        s3 = {
          endpoint = lib.mkOption {
            type = lib.types.str;
            default = "";
            example = "https://s3.us-east-1.amazonaws.com";
            description = "Endpoint S3 compatible (MinIO, R2, AWS...).";
          };
          bucket = lib.mkOption {
            type = lib.types.str;
            default = "";
            example = "attic-enerby";
            description = "Bucket donde se guardan los NAR.";
          };
          region = lib.mkOption {
            type = lib.types.str;
            default = "";
            example = "us-east-1";
            description = "Región S3 (\"auto\" en Cloudflare R2).";
          };
          credentialsFile = lib.mkOption {
            type = lib.types.str;
            default = "";
            description = ''
              Fichero de entorno (0400, root, fuera del store) con
              AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY y, si aplica,
              AWS_SESSION_TOKEN. Se añade como EnvironmentFile de atticd; lo
              aprovisiona sops u otro gestor de secretos en el host.
            '';
          };
        };
      };

      config = lib.mkMerge [
        (lib.mkIf cfg.enable {
          assertions = [
            {
              assertion = cfg.database != "postgresql" || lib.hasPrefix "postgresql://" cfg.databaseUrl;
              message = "my.atticd.databaseUrl debe ser una URL postgresql:// cuando database = \"postgresql\"";
            }
            {
              assertion =
                cfg.storage != "s3" || (cfg.s3.endpoint != "" && cfg.s3.bucket != "" && cfg.s3.region != "");
              message = "my.atticd.s3.endpoint, bucket y region son obligatorios cuando storage = \"s3\"";
            }
            {
              assertion =
                cfg.storage != "s3" || (cfg.s3.credentialsFile != "" && lib.hasPrefix "/" cfg.s3.credentialsFile);
              message = "my.atticd.s3.credentialsFile debe ser una ruta absoluta cuando storage = \"s3\"";
            }
          ];

          services.atticd = {
            enable = true;
            # La clave JWT (HS256) y las credenciales de S3 llegan por entorno
            # en runtime, nunca al store.
            environmentFile = serverEnvFile;
            settings = {
              listen = "127.0.0.1:8080";
              allowed-hosts = [
                "127.0.0.1:8080"
                "localhost:8080"
              ];
              api-endpoint = "http://127.0.0.1:8080/";
              # SQLite es válido y sigue siendo el default (QA). En producción
              # se recomienda PostgreSQL (config-template.toml).
              database.url =
                if cfg.database == "sqlite" then "sqlite:///var/lib/atticd/server.db?mode=rwc" else cfg.databaseUrl;
              storage =
                if cfg.storage == "local" then
                  {
                    type = "local";
                    path = "/var/lib/atticd/storage";
                  }
                else
                  {
                    type = "s3";
                    inherit (cfg.s3) endpoint bucket region;
                  };
              garbage-collection.interval = "12 hours";
            };
          };

          # El módulo de nixpkgs fija un único EnvironmentFile; con S3 hay que
          # añadir el de credenciales además del secreto HS256.
          systemd.services.atticd.serviceConfig.EnvironmentFile = lib.mkIf (cfg.storage == "s3") (
            lib.mkForce [
              serverEnvFile
              cfg.s3.credentialsFile
            ]
          );
        })

        # Cliente existente (modules/system/cache): misma opción, pero solo se
        # activa cuando ya se conoce la clave pública de la caché.
        (lib.mkIf (cfg.enable && cfg.publicKey != "" && options ? my.cache.attic) {
          my.cache.attic = {
            enable = true;
            url = "http://127.0.0.1:8080/" + cfg.cacheName;
            inherit (cfg) publicKey;
            inherit (cfg) tokenFile;
          };
        })
      ];
    };
}
