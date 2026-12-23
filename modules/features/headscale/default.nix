_: {
  flake.nixosModules.headscale =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.my.headscale = {
        enable = lib.mkEnableOption "malla zero-trust: servidor Headscale y cliente Tailscale en el host";

        address = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1";
          example = "0.0.0.0";
          description = ''
            Dirección de escucha de Headscale (listen_addr = address:port).
            El default es solo loopback; un host de QA puede abrirlo a la LAN.
          '';
        };

        serverUrl = lib.mkOption {
          type = lib.types.str;
          default = "http://127.0.0.1:8081";
          example = "http://192.0.2.10:8081";
          description = ''
            URL que Headscale anuncia a los clientes (server_url). Debe ser
            alcanzable por todos los nodos de la malla y usar https:// cuando
            my.headscale.tls.enable está activo.
          '';
        };

        tls = {
          enable = lib.mkEnableOption ''
            TLS autofirmado para Headscale: una CA local y un certificado de
            servidor generados con openssl en la activación (sin ACME)
          '';
        };

        tlsDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/headscale/tls";
          description = ''
            Directorio donde se guardan la CA (ca.crt/ca.key) y el certificado
            de servidor (server.crt/server.key) si my.headscale.tls.enable está
            activo. Debe persistir entre arranques: por defecto cae dentro de
            /var/lib/headscale.
          '';
        };

        policyFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          example = ./policy.hujson;
          description = ''
            Ruta a una política ACL en HuJSON (Headscale 0.29). null (default)
            significa sin política: Headscale permite todo el tráfico entre
            nodos (allow-all). Si se define, se configura policy.mode = "file"
            y policy.path con esta ruta.
          '';
        };

        tailscaleSsh.enable = lib.mkEnableOption ''
          Tailscale SSH en el host (services.tailscale.extraUpFlags = [ "--ssh" ]).
          Requiere una regla ssh en la política ACL; si la política es incorrecta
          puede bloquear el acceso por la malla. La consola local es la vía de
          reversión.
        '';
      };

      config = lib.mkMerge [
        (lib.mkIf config.my.headscale.enable {
          # Opciones verificadas contra el módulo de nixpkgs
          # (nixos/modules/services/networking/headscale.nix, nixos-26.11) y
          # config-example.yaml de headscale 0.29.8.
          services.headscale = {
            enable = true;
            # Loopback por defecto. El puerto 8080 lo ocupa Attic
            # (modules/features/atticd), así que Headscale usa 8081.
            address = config.my.headscale.address;
            port = 8081;

            settings = {
              server_url = config.my.headscale.serverUrl;

              # En 0.29 ya no existe ip_prefixes: el módulo expone
              # prefixes.v4/v6 (defaults: 100.64.0.0/10 y fd7a:115c:a1e0::/48).
              prefixes.v4 = "100.64.0.0/10";

              # El listener de métricas por defecto es 127.0.0.1:9090, el mismo
              # que Prometheus en enerbyvm. Se mueve a 9091.
              metrics_listen_addr = "127.0.0.1:9091";
              # El default de la CLI es :50443 (todas las interfaces).
              grpc_listen_addr = "127.0.0.1:50443";

              dns = {
                magic_dns = true;
                base_domain = "enerbyvm.mesh";
                # No reescribir el DNS del host de QA. Si se quiere probar
                # MagicDNS en el cliente: tailscale up --accept-dns.
                override_local_dns = false;
              };

              # DERP embebido no aplica: headscale exige server_url https para
              # él (config-example.yaml, 0.29.8) y el default del módulo es
              # http. Se conserva el mapa DERP público por defecto (requiere
              # internet).
            };
          };

          # Cliente en el propio host, nodo de prueba de la malla.
          services.tailscale.enable = true;
        })

        (lib.mkIf (config.my.headscale.enable && config.my.headscale.tailscaleSsh.enable) {
          # Tailscale SSH intercepta el puerto 22 SOLO en la interfaz tailnet;
          # el SSH de la LAN no se ve afectado. La ACL ssh decide quién entra.
          services.tailscale.extraUpFlags = [ "--ssh" ];
        })

        (lib.mkIf (config.my.headscale.enable && config.my.headscale.policyFile != null) {
          # Sin política (null) Headscale es allow-all. Con fichero, el modo
          # "file" hace que se sirva esa política y se deniegue por defecto lo
          # que no casan las reglas.
          services.headscale.settings.policy = {
            mode = "file";
            path = config.my.headscale.policyFile;
          };
        })

        (lib.mkIf (config.my.headscale.enable && config.my.headscale.tls.enable) {
          assertions = [
            {
              assertion = lib.hasPrefix "https://" config.my.headscale.serverUrl;
              message = ''
                my.headscale.tls.enable requiere que my.headscale.serverUrl
                empiece por https:// (si es http el cliente Tailscale no usa TLS).
              '';
            }
          ];

          services.headscale.settings = {
            tls_cert_path = "${config.my.headscale.tlsDir}/server.crt";
            tls_key_path = "${config.my.headscale.tlsDir}/server.key";
          };

          # CA y certificado autofirmado de QA. Idempotente: si los ficheros ya
          # existen no se tocan. No depende de la red ni de ACME, así que puede
          # generarlos en la activación aunque no haya internet. Las claves
          # viven en disco, nunca en el store de Nix.
          systemd.services.headscale-tls = {
            description = "CA local y certificado TLS autofirmado de Headscale (QA)";
            wantedBy = [ "multi-user.target" ];
            before = [ "headscale.service" ];
            path = [
              pkgs.coreutils
              pkgs.openssl
            ];

            script = ''
              set -euo pipefail
              umask 077
              dir=${lib.escapeShellArg config.my.headscale.tlsDir}

              install -d -m 0700 -o headscale -g headscale "$dir"
              chown headscale:headscale "$dir"
              chmod 0700 "$dir"

              if ! test -s "$dir/ca.crt" || ! test -s "$dir/ca.key"; then
                openssl req -x509 -newkey rsa:3072 -sha256 -days 3650 -nodes \
                  -keyout "$dir/ca.key" -out "$dir/ca.crt" \
                  -subj "/CN=enerbyvm Headscale QA CA"
              fi

              if ! test -s "$dir/server.crt" || ! test -s "$dir/server.key"; then
                openssl req -newkey rsa:3072 -sha256 -nodes \
                  -keyout "$dir/server.key" -out "$dir/server.csr" \
                  -subj "/CN=enerbyvm.mesh"
                # SAN del diseño de QA: LAN de la VM, loopback y MagicDNS.
                printf '%s\n' \
                  'subjectAltName = IP:${config.my.networking.lanAddress}, IP:127.0.0.1, DNS:enerbyvm.mesh, DNS:localhost' \
                  'basicConstraints = CA:FALSE' \
                  'keyUsage = digitalSignature, keyEncipherment' \
                  'extendedKeyUsage = serverAuth' > "$dir/server.ext"
                openssl x509 -req -sha256 -days 825 \
                  -in "$dir/server.csr" -CA "$dir/ca.crt" -CAkey "$dir/ca.key" \
                  -CAserial "$dir/ca.srl" -CAcreateserial \
                  -out "$dir/server.crt" -extfile "$dir/server.ext"
                rm -f "$dir/server.csr" "$dir/server.ext" "$dir/ca.srl"
              fi

              # Headscale corre como usuario headscale y debe leer la clave del
              # servidor; la clave de la CA se queda solo para root.
              chown headscale:headscale "$dir/server.key"
              chmod 0600 "$dir/ca.key" "$dir/server.key"
              chmod 0644 "$dir/ca.crt" "$dir/server.crt"
            '';

            serviceConfig = {
              Type = "oneshot";
              RemainAfterExit = true;
            };
          };

          systemd.services.headscale = {
            requires = [ "headscale-tls.service" ];
            after = [ "headscale-tls.service" ];
          };

          # tailscaled hace el TLS contra Headscale (la CLI solo habla con el
          # daemon por el socket), así que la CA se configura en el servicio y
          # no en cada invocación de tailscale. tailscaled corre como root:
          # puede atravesar el directorio 0700 de headscale y leer ca.crt
          # (0644). wants+after garantizan que la CA ya existe al arrancar.
          systemd.services.tailscaled = {
            environment.SSL_CERT_FILE = "${config.my.headscale.tlsDir}/ca.crt";
            wants = [ "headscale-tls.service" ];
            after = [ "headscale-tls.service" ];
          };
        })
      ];
    };
}
