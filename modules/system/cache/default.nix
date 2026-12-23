_: {
  flake.nixosModules.cache =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.my.cache.attic = {
        enable = lib.mkEnableOption "Attic como caché binaria";
        url = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "https://attic.example.org/enerby";
          description = ''
            URL del substituter de Attic (servidor y nombre de caché). El último
            segmento de la ruta se usa como nombre de caché al empujar.
          '';
        };
        publicKey = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "enerby:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
          description = "Clave pública de confianza de la caché (<nombre>:<base64>).";
        };
        tokenFile = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/attic/token";
          description = ''
            Fichero con el token de escritura. El post-build-hook lo lee en
            runtime; su contenido nunca entra en el store de Nix.
          '';
        };
      };

      config = lib.mkIf config.my.cache.attic.enable {
        assertions = [
          {
            assertion = config.my.cache.attic.url != "";
            message = "my.cache.attic.url no puede estar vacío si Attic está habilitado";
          }
          {
            assertion = config.my.cache.attic.publicKey != "";
            message = "my.cache.attic.publicKey no puede estar vacío si Attic está habilitado";
          }
        ];

        nix.settings.substituters = [ config.my.cache.attic.url ];
        nix.settings.trusted-public-keys = [ config.my.cache.attic.publicKey ];
        environment.systemPackages = [ pkgs.attic-client ];

        # Hook best-effort: si no hay token (o el push falla), el build local no
        # se rompe. La config del cliente se genera en un directorio temporal y
        # apunta al tokenFile; el token no se copia al store.
        nix.settings.post-build-hook = pkgs.writeShellScript "attic-post-build-hook" ''
          set -eu

          tokenFile=${lib.escapeShellArg config.my.cache.attic.tokenFile}
          if [ ! -r "$tokenFile" ]; then
            exit 0
          fi

          url=${lib.escapeShellArg config.my.cache.attic.url}
          url="''${url%/}"
          cache="''${url##*/}"
          endpoint="''${url%/*}/"

          cfgDir="$(mktemp -d)"
          trap 'rm -rf "$cfgDir"' EXIT
          export XDG_CONFIG_HOME="$cfgDir"
          mkdir -p "$cfgDir/attic"
          cat > "$cfgDir/attic/config.toml" <<EOF
          default-server = "cache"

          [servers.cache]
          endpoint = "$endpoint"
          token-file = "$tokenFile"
          EOF

          if [ -z "''${OUT_PATHS:-}" ]; then
            exit 0
          fi

          if ! ${lib.getExe pkgs.attic-client} push "cache:$cache" $OUT_PATHS; then
            echo "attic: no se pudo empujar a $url" >&2
          fi
        '';
      };
    };
}
