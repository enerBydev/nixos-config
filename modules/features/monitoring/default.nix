{ ... }: {
  flake.nixosModules.monitoring = { config, lib, ... }: {
    options.my.monitoring.enable = lib.mkEnableOption "monitoring stack";

    config = lib.mkIf config.my.monitoring.enable {
      # Todo el stack escucha solo en 127.0.0.1 y ningún módulo abre puertos
      # en el firewall. El acceso es por túnel SSH (ver runbook de observabilidad).
      services.prometheus = {
        enable = true;
        retentionTime = "30d";
        listenAddress = "127.0.0.1";

        # Alloy envía las métricas por remote write; Prometheus debe aceptarlo.
        extraFlags = [ "--web.enable-remote-write-receiver" ];

        exporters.node = {
          enable = true;
          listenAddress = "127.0.0.1";
        };
      };

      services.grafana = {
        enable = true;
        settings.server.http_addr = "127.0.0.1";
        # QA: clave heredada de Grafana, solo válida para la VM. Antes del
        # servidor real debe venir de sops con file provider ($__file{...}).
        settings.security.secret_key = "grafana-example-key-redacted";
      };

      services.loki = {
        enable = true;
        # Configuración mínima de un Loki 3.x monolítico con almacenamiento
        # local, retención y compactor. El módulo la valida con -verify-config.
        configuration = {
          auth_enabled = false;

          server = {
            http_listen_address = "127.0.0.1";
            http_listen_port = 3100;
            grpc_listen_address = "127.0.0.1";
            grpc_listen_port = 9096;
          };

          common = {
            instance_addr = "127.0.0.1";
            path_prefix = "/var/lib/loki";
            storage.filesystem = {
              chunks_directory = "/var/lib/loki/chunks";
              rules_directory = "/var/lib/loki/rules";
            };
            replication_factor = 1;
            ring.kvstore.store = "inmemory";
          };

          schema_config.configs = [
            {
              from = "2024-01-01";
              store = "tsdb";
              object_store = "filesystem";
              schema = "v13";
              index = {
                prefix = "index_";
                period = "24h";
              };
            }
          ];

          # Retención de 30 días: limits_config + compactor.
          limits_config.retention_period = "30d";
          compactor = {
            working_directory = "/var/lib/loki/compactor";
            retention_enabled = true;
            delete_request_store = "filesystem";
          };
        };
      };

      services.alloy = {
        enable = true;
        # Explícito aunque sea el valor por defecto de Alloy.
        extraFlags = [ "--server.http.listen-addr=127.0.0.1:12345" ];
      };

      # Ingesta única (ADR-0010): journal a Loki y node exporter a Prometheus.
      environment.etc."alloy/config.alloy".text = ''
        // Logs: journal del sistema -> Loki
        loki.source.journal "journal" {
          forward_to = [loki.write.local.receiver]
        }

        loki.write "local" {
          endpoint {
            url = "http://127.0.0.1:3100/loki/api/v1/push"
          }
        }

        // Métricas: node exporter -> Prometheus (remote write)
        prometheus.scrape "node" {
          targets = [{ __address__ = "127.0.0.1:9100" }]
          forward_to = [prometheus.remote_write.local.receiver]
        }

        prometheus.remote_write "local" {
          endpoint {
            url = "http://127.0.0.1:9090/api/v1/write"
          }
        }
      '';
    };
  };
}
