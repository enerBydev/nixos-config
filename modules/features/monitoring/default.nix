_: {
  flake.nixosModules.monitoring =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # Relabeling común de las sondas blackbox: la URL del target viaja como
      # __param_target, se conserva como label instance y la dirección real
      # que se scrapea pasa a ser el exporter.
      probeRelabelConfigs = [
        {
          source_labels = [ "__address__" ];
          target_label = "__param_target";
        }
        {
          source_labels = [ "__param_target" ];
          target_label = "instance";
        }
        {
          target_label = "__address__";
          replacement = "127.0.0.1:9115";
        }
      ];
    in
    {
      options.my.monitoring = {
        enable = lib.mkEnableOption "monitoring stack";

        blackbox.insecureSkipVerify = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = ''
            Desactiva la verificación del certificado TLS en las sondas HTTP de
            blackbox. Solo para QA con TLS autofirmado: nunca en producción.
          '';
        };
      };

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
            # Colector systemd: expone node_systemd_unit_state, del que dependen
            # las alertas de unidades fallidas (incluido el backup de Grafana).
            # El módulo de NixOS añade AF_UNIX al sandbox cuando está activo.
            enabledCollectors = [ "systemd" ];
          };

          # Sondas HTTP activas. El exporter escucha en loopback como el resto
          # del stack: Prometheus le pide /probe?target=<url>&module=<módulo> y
          # él hace la petición real.
          exporters.blackbox = {
            enable = true;
            listenAddress = "127.0.0.1";
            # El módulo de nixpkgs exige un fichero de configuración y valida su
            # sintaxis con `blackbox_exporter --config.check` al construir.
            configFile = (pkgs.formats.yaml { }).generate "blackbox.yml" {
              modules = {
                # Módulo por defecto: valida el certificado TLS. Lo usan Grafana
                # y Attic, y cualquier sonda HTTPS futura debe heredar esta
                # validación en lugar del skip de QA.
                http_2xx = {
                  prober = "http";
                  timeout = "5s";
                  http.preferred_ip_protocol = "ip4";
                };
              }
              // lib.optionalAttrs config.my.monitoring.blackbox.insecureSkipVerify {
                # QA: Headscale en enerbyvm sirve TLS autofirmado (CA local,
                # #29c). El skip vive en su propio módulo, usado solo por el
                # job blackbox-insecure: no debilita http_2xx.
                http_2xx_insecure = {
                  prober = "http";
                  timeout = "5s";
                  http = {
                    preferred_ip_protocol = "ip4";
                    tls_config.insecure_skip_verify = true;
                  };
                };
              };
            };
          };

          # Objetivos que Prometheus scrapea directamente. Son los que permiten
          # detectar la caída del propio Alloy o de Prometheus: si dependieran
          # del remote write de Alloy, la serie up desaparecería con el servicio
          # caído y la alerta nunca podría dispararse.
          scrapeConfigs = [
            {
              job_name = "prometheus";
              static_configs = [
                { targets = [ "127.0.0.1:9090" ]; }
              ];
            }
            {
              job_name = "alloy";
              static_configs = [
                { targets = [ "127.0.0.1:12345" ]; }
              ];
            }
            # Sondas HTTP: blackbox hace la petición y Prometheus solo recoge el
            # resultado (probe_success). Grafana y Attic usan http_2xx, que
            # valida TLS (Attic es HTTP local; Grafana se sondea en su endpoint
            # de salud, no en /, que responde 302 hacia /login).
            {
              job_name = "blackbox";
              metrics_path = "/probe";
              params = {
                module = [ "http_2xx" ];
              };
              static_configs = [
                {
                  targets = [
                    "http://127.0.0.1:3000/api/health" # Grafana
                    "http://127.0.0.1:8080" # Attic
                  ];
                }
              ];
              relabel_configs = probeRelabelConfigs;
            }
            # QA: Headscale sirve TLS autofirmado en enerbyvm. Su sonda va en un
            # job aparte con http_2xx_insecure para que el skip TLS no se
            # aplique a Grafana, Attic ni a futuras sondas HTTPS.
          ]
          ++ lib.optionals config.my.monitoring.blackbox.insecureSkipVerify [
            {
              job_name = "blackbox-insecure";
              metrics_path = "/probe";
              params = {
                module = [ "http_2xx_insecure" ];
              };
              static_configs = [
                { targets = [ "https://127.0.0.1:8081/health" ]; } # Headscale
              ];
              relabel_configs = probeRelabelConfigs;
            }
          ];

          # Reglas de alerta. El módulo las valida con promtool al construir, así
          # que un YAML inválido rompe el build, no el arranque.
          rules = [
            ''
              groups:
                - name: basic
                  rules:
                    # InstanceDown queda como catch-all para jobs sin alerta
                    # propia. Alloy y node exporter sí la tienen (AlloyDown,
                    # NodeExporterDown) con anotaciones que nombran el componente
                    # y su impacto, así que se excluyen aquí: un solo fallo debe
                    # generar una sola notificación. El job prometheus se deja:
                    # su up == 0 no lo cubre PrometheusSelfMissing, que solo
                    # detecta la serie ausente.
                    - alert: InstanceDown
                      expr: up{job!~"alloy|prometheus.scrape.node"} == 0
                      for: 5m
                      labels:
                        severity: critical
                      annotations:
                        summary: "Instancia {{ $labels.instance }} caída"
                        description: "El job {{ $labels.job }} no responde desde hace 5 minutos."

                # Nombres de job reales, no inventados: Alloy pone al scrape de
                # node exporter el nombre completo de su componente
                # (prometheus.scrape.node) y los jobs alloy/prometheus se
                # declaran arriba en scrapeConfigs.
                - name: infrastructure
                  rules:
                    - alert: NodeExporterDown
                      expr: up{job="prometheus.scrape.node"} == 0
                      for: 5m
                      labels:
                        severity: critical
                      annotations:
                        summary: "node exporter caído"
                        description: "Alloy no puede scrapear node exporter (up == 0) desde hace 5 minutos."

                    - alert: AlloyDown
                      expr: up{job="alloy"} == 0
                      for: 5m
                      labels:
                        severity: critical
                      annotations:
                        summary: "Alloy caído"
                        description: "Prometheus no puede scrapear Alloy (127.0.0.1:12345) desde hace 5 minutos: se pierden logs y métricas."

                    # La sonda HTTP no devuelve 2xx (Grafana, Attic o Headscale).
                    # Acotada a los jobs de blackbox: probe_success solo existe
                    # ahí y un job futuro (p. ej. TCP) no debe heredar la alerta.
                    # Si el propio blackbox exporter cae no hay serie
                    # probe_success y esta regla no dispara: lo cubre
                    # InstanceDown con up{job=~"blackbox.*"}.
                    - alert: BlackboxProbeFailed
                      expr: probe_success{job=~"blackbox.*"} == 0
                      for: 5m
                      labels:
                        severity: critical
                      annotations:
                        summary: "Sonda HTTP fallando: {{ $labels.instance }}"
                        description: "El probe HTTP contra {{ $labels.instance }} no devuelve 2xx desde hace 5 minutos."

                    - alert: PrometheusSelfMissing
                      expr: absent(up{job="prometheus"})
                      for: 5m
                      labels:
                        severity: critical
                      annotations:
                        summary: "Prometheus no se está scrapeando a sí mismo"
                        description: "Falta la serie up{job=\"prometheus\"}: el self-scrape de 127.0.0.1:9090 no está configurado o su serie expiró. No detecta un Prometheus caído: sin Prometheus vivo esta regla no se evalúa."

                    # Se agrupa por (instance, device): /, /home y /nix son
                    # subvolúmenes btrfs del mismo dispositivo y reportan el
                    # mismo espacio libre, así que sin agregar habría una alerta
                    # por mountpoint. min() conserva el subvolumen más lleno.
                    # Se excluyen pseudo-filesystems y montajes de solo lectura
                    # (node_filesystem_readonly), donde llenarse no aplica.
                    - alert: FilesystemAlmostFull
                      expr: |
                        min by (instance, device) (
                          (
                            node_filesystem_avail_bytes{fstype!~"tmpfs|devtmpfs|overlay|squashfs|ramfs|proc|sysfs|cgroup2?|devpts|mqueue|debugfs|tracefs|securityfs|pstore|configfs|fusectl|hugetlbfs|binfmt_misc|nsfs|autofs|rpc_pipefs"}
                            / node_filesystem_size_bytes{fstype!~"tmpfs|devtmpfs|overlay|squashfs|ramfs|proc|sysfs|cgroup2?|devpts|mqueue|debugfs|tracefs|securityfs|pstore|configfs|fusectl|hugetlbfs|binfmt_misc|nsfs|autofs|rpc_pipefs"}
                          )
                          and on (instance, device, mountpoint) (node_filesystem_readonly == 0)
                        ) < 0.10
                      for: 15m
                      labels:
                        severity: warning
                      annotations:
                        summary: "Filesystem {{ $labels.device }} casi lleno en {{ $labels.instance }}"
                        description: "Algún punto de montaje de {{ $labels.device }} tiene menos del 10% libre desde hace 15 minutos (subvolúmenes agrupados por dispositivo)."

                    # Unidades systemd en failed. El colector systemd de node
                    # exporter expone node_systemd_unit_state con los labels
                    # name (unidad), state y type. La regla genérica filtra el
                    # ruido de arranque: solo service|timer|socket|mount (deja
                    # fuera targets, slices y scopes) y descarta user@* (gestor
                    # de usuario), session-*/ *.scope (unidades transitorias de
                    # sesión) y systemd-fsck@*, que tiene su propia alerta
                    # (FsckFailed, critical): un fsck fallido es corrupción del
                    # filesystem o error de I/O, no un servicio roto, y merece
                    # severidad crítica sin notificarse dos veces.
                    # GrafanaBackupFailed concreta el fallo del backup diario con
                    # un mensaje accionable (ambas disparan para
                    # grafana-backup.service: la específica no la excluye).
                    - alert: SystemdUnitFailed
                      expr: node_systemd_unit_state{state="failed",type=~"service|timer|socket|mount",name!~"user@.*|session-.*|systemd-fsck@.*|.*\\.scope"} == 1
                      for: 5m
                      labels:
                        severity: warning
                      annotations:
                        summary: "Unidad systemd fallida: {{ $labels.name }}"
                        description: "{{ $labels.name }} ({{ $labels.type }}) lleva 5 minutos en estado failed."

                    - alert: GrafanaBackupFailed
                      expr: node_systemd_unit_state{name="grafana-backup.service",state="failed"} == 1
                      for: 5m
                      labels:
                        severity: warning
                      annotations:
                        summary: "Backup de Grafana fallando"
                        description: "grafana-backup.service está en failed desde hace 5 minutos: revisa systemctl status grafana-backup.service y el espacio en /var/backup/grafana."

                    # fsck en failed es señal de filesystem corrupto o de I/O:
                    # critical y con la unidad en el mensaje, no la severidad
                    # warning de la regla genérica (que excluye systemd-fsck@*).
                    - alert: FsckFailed
                      expr: node_systemd_unit_state{name=~"systemd-fsck@.*",state="failed"} == 1
                      for: 5m
                      labels:
                        severity: critical
                      annotations:
                        summary: "fsck falló: {{ $labels.name }}"
                        description: "{{ $labels.name }} está en failed desde hace 5 minutos: fsck no pudo verificar o reparar el filesystem. Revisa journalctl -u {{ $labels.name }} y dmesg por errores de I/O o corrupción."

                # SLO de disponibilidad de las sondas HTTP (#41). Las recording
                # rules no agregan: conservan los labels del probe (instance es
                # la URL sondeada), así que el ratio y el burn rate son por
                # target. Va como grupo dentro del mismo YAML: el módulo
                # concatena services.prometheus.rules en un solo fichero y un
                # segundo documento con `groups:` sería una clave duplicada.
                - name: slo
                  rules:
                    - record: slo:probe_availability:ratio_5m
                      expr: avg_over_time(probe_success{job=~"blackbox.*"}[5m])
                    - record: slo:probe_availability:ratio_1h
                      expr: avg_over_time(probe_success{job=~"blackbox.*"}[1h])
                    - record: slo:probe_availability:ratio_6h
                      expr: avg_over_time(probe_success{job=~"blackbox.*"}[6h])

                    # Muestras presentes en cada ventana. avg_over_time promedia
                    # solo las muestras que existen: con la serie recién creada
                    # (arranque o alta de un target), un único fallo da ratio 0 y
                    # el burn rate dispararía con datos parciales. Estas reglas
                    # permiten exigir suficiencia de datos en las alertas.
                    # Las sondas se scrapean cada 1m (scrape_interval por
                    # defecto: el módulo no configura otro), así que 1h ≈ 60
                    # muestras y 6h ≈ 360. Los umbrales de las alertas (> 50 y
                    # > 300) exigen ~50 min y ~5 h de datos, tolerando algún
                    # scrape perdido; con scrape de 15s serían > 200 y > 1200.
                    # Si cambia el intervalo de scrape, hay que ajustarlos.
                    - record: slo:probe_samples:count_1h
                      expr: count_over_time(probe_success{job=~"blackbox.*"}[1h])
                    - record: slo:probe_samples:count_6h
                      expr: count_over_time(probe_success{job=~"blackbox.*"}[6h])

                    # Burn rate: fast agota el presupuesto de error (1% en 1h),
                    # slow detecta degradación sostenida (0.5% en 6h). Ambos
                    # objetivos dejan margen sobre el ratio 1.0 de un probe sano.
                    # El `and` con el conteo exige ventana completa (warm-up):
                    # sin suficiencia de datos no se juzga el burn rate. Una
                    # caída puntual la cubre BlackboxProbeFailed a los 5m.
                    - alert: SloFastBurn
                      expr: slo:probe_availability:ratio_1h < 0.99 and slo:probe_samples:count_1h > 50
                      for: 5m
                      labels:
                        severity: critical
                        slo: probe_availability
                      annotations:
                        summary: "Fast burn del SLO de disponibilidad: {{ $labels.instance }}"
                        description: "La disponibilidad de {{ $labels.instance }} en 1h es {{ $value }} (objetivo >= 0.99)."
                    - alert: SloSlowBurn
                      expr: slo:probe_availability:ratio_6h < 0.995 and slo:probe_samples:count_6h > 300
                      for: 30m
                      labels:
                        severity: warning
                        slo: probe_availability
                      annotations:
                        summary: "Slow burn del SLO de disponibilidad: {{ $labels.instance }}"
                        description: "La disponibilidad de {{ $labels.instance }} en 6h es {{ $value }} (objetivo >= 0.995)."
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
              # name solo existe en las alertas de unidades systemd: agrupar por
              # él separa cada unidad fallida (dos unidades distintas son dos
              # incidentes y no deben compartir notificación) y deja igual al
              # resto, que no lleva ese label (valor vacío).
              group_by = [
                "alertname"
                "instance"
                "name"
              ];
              group_wait = "30s";
              group_interval = "5m";
              repeat_interval = "4h";
            };
            # Inhibición: grafana-backup.service dispara la alerta específica y
            # la genérica de unidades. Mientras GrafanaBackupFailed esté activa,
            # SystemdUnitFailed no vuelve a notificar la misma unidad. equal usa
            # los labels comunes reales de ambas reglas (ambas nacen de
            # node_systemd_unit_state): instance identifica el host/exporter y
            # name la unidad.
            inhibit_rules = [
              {
                source_matchers = [ "alertname=\"GrafanaBackupFailed\"" ];
                target_matchers = [ "alertname=\"SystemdUnitFailed\"" ];
                equal = [
                  "instance"
                  "name"
                ];
              }
            ];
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
              # Topic de QA, documentado en el runbook.
              notification.topic = "enerbyvm-qa-alerts";
            };
          };
          # Token con el que el puente publica en ntfy. Va en un fichero aparte
          # (sops) que el módulo pasa como credencial de systemd; el store solo
          # contiene la configuración no secreta.
          extraConfigFiles = lib.mkIf config.my.sops.enable [ config.sops.secrets.ntfy-bridge-auth.path ];
        };

        # ntfy solo en localhost y con acceso anónimo denegado.
        services.ntfy-sh = {
          enable = true;
          settings = {
            base-url = "http://127.0.0.1:2586";
            listen-http = "127.0.0.1:2586";
            # Retención de mensajes: 24h (el valor por defecto es 12h). El
            # cache-file y el attachment-cache-dir los fija el módulo de nixpkgs
            # en /var/lib/ntfy-sh (StateDirectory persistente).
            cache-duration = "24h";
            # Usuarios, tokens y ACL llegan por environmentFile
            # (NTFY_AUTH_USERS/TOKENS/ACCESS); sin entrada en la ACL, se
            # deniega todo.
            auth-default-access = "deny-all";
          };
          # Credenciales de ntfy desde /run/secrets, nunca en el store.
          environmentFile = lib.mkIf config.my.sops.enable config.sops.secrets.ntfy-auth-env.path;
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
            # WAL (Grafana 13, "[database] wal"): con el journal clásico el
            # .backup del snapshot diario toma un lock exclusivo que compite
            # con las escrituras de Grafana y produce SQLITE_BUSY. En WAL los
            # lectores no bloquean al escritor (ni al revés). Grafana guarda
            # el journal mode en la propia base: volver a false la deja en
            # DELETE en el siguiente arranque.
            database.wal = true;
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
