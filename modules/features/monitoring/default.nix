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

        # Reglas de alerta básicas. El módulo las valida con promtool al
        # construir, así que un YAML inválido rompe el build, no el arranque.
        rules = [
          ''
            groups:
              - name: basic
                rules:
                  - alert: InstanceDown
                    expr: up == 0
                    for: 5m
                    labels:
                      severity: critical
                    annotations:
                      summary: "Instancia {{ $labels.instance }} caída"
                      description: "El job {{ $labels.job }} no responde desde hace 5 minutos."
          ''
        ];

        # Alertmanager local en 9093.
        alertmanagers = [
          {
            static_configs = [
              { targets = [ "127.0.0.1:9093" ]; }
            ];
          }
        ];
      };

      services.prometheus.alertmanager = {
        enable = true;
        listenAddress = "127.0.0.1";
        configuration = {
          route = {
            receiver = "ntfy";
            group_by = [
              "alertname"
              "instance"
            ];
            group_wait = "30s";
            group_interval = "5m";
            repeat_interval = "4h";
          };
          receivers = [
            {
              name = "ntfy";
              webhook_configs = [
                {
                  # Puente alertmanager-ntfy (escucha en 127.0.0.1:8000).
                  url = "http://127.0.0.1:8000/hook";
                  send_resolved = true;
                }
              ];
            }
          ];
        };
      };

      # Puente Alertmanager -> ntfy: convierte el webhook en un mensaje ntfy.
      services.prometheus.alertmanager-ntfy = {
        enable = true;
        settings = {
          http.addr = "127.0.0.1:8000";
          ntfy = {
            baseurl = "http://127.0.0.1:2586";
            # Topic de QA, documentado en el runbook. No es un secreto: ntfy
            # solo escucha en localhost y cualquiera con acceso al host puede
            # suscribirse.
            notification.topic = "enerbyvm-qa-alerts";
          };
        };
      };

      # ntfy solo en localhost, sin auth: suficiente para el QA de la VM.
      services.ntfy-sh = {
        enable = true;
        settings = {
          base-url = "http://127.0.0.1:2586";
          listen-http = "127.0.0.1:2586";
        };
      };

      services.grafana = {
        enable = true;
        settings = {
          server.http_addr = "127.0.0.1";
          security = {
            admin_user = "admin";
            # File provider de Grafana: la contraseña y la clave de firma se
            # leen de /run/secrets (sops-nix), nunca del store de Nix.
            admin_password = "$__file{/run/secrets/grafana-admin-password}";
            secret_key = "$__file{/run/secrets/grafana-secret-key}";
          };
        };

        # Datasources por código, apuntando a los servicios locales.
        provision.datasources.settings = {
          apiVersion = 1;
          datasources = [
            {
              name = "Prometheus";
              type = "prometheus";
              uid = "prometheus";
              access = "proxy";
              url = "http://127.0.0.1:9090";
              isDefault = true;
              editable = false;
              jsonData.timeInterval = "15s";
            }
            {
              name = "Loki";
              type = "loki";
              uid = "loki";
              access = "proxy";
              url = "http://127.0.0.1:3100";
              editable = false;
            }
          ];
        };

        # Dashboards por código: el provider vigila ./dashboards y no permite
        # ediciones desde la UI (lo que se edite en la UI no sobrevive).
        provision.dashboards.settings = {
          apiVersion = 1;
          providers = [
            {
              name = "nixos";
              orgId = 1;
              folder = "NixOS";
              type = "file";
              disableDeletion = true;
              allowUiUpdates = false;
              updateIntervalSeconds = 30;
              options.path = ./dashboards;
            }
          ];
        };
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
