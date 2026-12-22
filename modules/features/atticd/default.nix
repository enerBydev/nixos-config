{ ... }: {
  flake.nixosModules.atticd = { config, lib, options, ... }: {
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
    };

    config = lib.mkMerge [
      (lib.mkIf config.my.atticd.enable {
        services.atticd = {
          enable = true;
          # La clave JWT (HS256) llega por sops en runtime, nunca al store.
          environmentFile =
            if config.my.sops.enable
            then config.sops.secrets.atticd-env.path
            else "/run/secrets/atticd.env";
          settings = {
            listen = "127.0.0.1:8080";
            allowed-hosts = [ "127.0.0.1:8080" "localhost:8080" ];
            api-endpoint = "http://127.0.0.1:8080/";
            # PostgreSQL no es obligatorio: SQLite es válido y es el valor por
            # defecto del módulo de nixpkgs. En producción se recomienda
            # PostgreSQL (config-template.toml), pero la VM es QA de un nodo.
            database.url = "sqlite:///var/lib/atticd/server.db?mode=rwc";
            storage = {
              type = "local";
              path = "/var/lib/atticd/storage";
            };
            garbage-collection.interval = "12 hours";
          };
        };
      })

      # Cliente existente (modules/system/cache): misma opción, pero solo se
      # activa cuando ya se conoce la clave pública de la caché.
      (lib.mkIf
        (config.my.atticd.enable
          && config.my.atticd.publicKey != ""
          && options ? my.cache.attic)
        {
          my.cache.attic = {
            enable = true;
            url = "http://127.0.0.1:8080/${config.my.atticd.cacheName}";
            publicKey = config.my.atticd.publicKey;
            tokenFile = config.my.atticd.tokenFile;
          };
        })
    ];
  };
}
