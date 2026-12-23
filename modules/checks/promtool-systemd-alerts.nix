{ self, lib, ... }: {
  perSystem = { pkgs, ... }: {
    # Test permanente de las alertas de unidades systemd (#27o): el VM test
    # solo verifica que node_systemd_unit_state existe; este check fija el
    # filtro (qué unidades disparan y cuáles no) y el estado que se mira.
    #
    # Las reglas se leen de la configuración evaluada de enerbyvm, no de una
    # copia: si el módulo cambia, el test cambia con él. El módulo de nixpkgs
    # concatena services.prometheus.rules en un único fichero YAML, así que
    # aquí se hace lo mismo.
    checks.promtool-systemd-alerts =
      let
        rulesYaml = lib.concatMapStringsSep "\n" (
          rule: if builtins.typeOf rule == "path" then builtins.readFile rule else rule
        ) self.nixosConfigurations.enerbyvm.config.services.prometheus.rules;

        # Casos (intervalo 1m; for: 5m, así que a los 4m aún no dispara y
        # a los 5m sí):
        #   a) broken.service failed: SystemdUnitFailed no dispara a los 4m
        #      (for sin cumplir) y sí a los 5m (for cumplido) y a los 10m.
        #   b) user@, session scope, slice failed y unidad sana: no disparan.
        #   c) grafana-backup.service failed: GrafanaBackupFailed dispara.
        #   d) fsck failed: FsckFailed (critical) dispara y la genérica NO
        #      (systemd-fsck@* sigue excluida para no duplicar).
        systemdTests = ''
          rule_files:
            - rules.yaml
          evaluation_interval: 1m
          tests:
            # a) Un servicio roto dispara la alerta genérica tras el for.
            - interval: 1m
              input_series:
                - series: 'node_systemd_unit_state{name="broken.service",state="failed",type="service"}'
                  values: '1x10'
              alert_rule_test:
                # Antes de cumplirse el for (5m): sigue pendiente, sin alerta.
                - eval_time: 4m
                  alertname: SystemdUnitFailed
                  exp_alerts: []
                # Justo al cumplirse el for: ya dispara. Con el caso de 4m
                # (sin alerta) el for queda acotado a (4m, 5m].
                - eval_time: 5m
                  alertname: SystemdUnitFailed
                  exp_alerts:
                    - exp_labels:
                        name: broken.service
                        state: failed
                        type: service
                        severity: warning
                      exp_annotations:
                        summary: "Unidad systemd fallida: broken.service"
                        description: "broken.service (service) lleva 5 minutos en estado failed."
                - eval_time: 10m
                  alertname: SystemdUnitFailed
                  exp_alerts:
                    - exp_labels:
                        name: broken.service
                        state: failed
                        type: service
                        severity: warning
                      exp_annotations:
                        summary: "Unidad systemd fallida: broken.service"
                        description: "broken.service (service) lleva 5 minutos en estado failed."

            # b) Ruido de sesión y usuario, un slice failed y una unidad sana:
            # ninguna de las tres alertas dispara.
            - interval: 1m
              input_series:
                - series: 'node_systemd_unit_state{name="user@1000.service",state="failed",type="service"}'
                  values: '1x10'
                - series: 'node_systemd_unit_state{name="session-1.scope",state="failed",type="scope"}'
                  values: '1x10'
                - series: 'node_systemd_unit_state{name="system-foo.slice",state="failed",type="slice"}'
                  values: '1x10'
                - series: 'node_systemd_unit_state{name="healthy.service",state="active",type="service"}'
                  values: '1x10'
              alert_rule_test:
                - eval_time: 10m
                  alertname: SystemdUnitFailed
                  exp_alerts: []
                - eval_time: 10m
                  alertname: FsckFailed
                  exp_alerts: []
                - eval_time: 10m
                  alertname: GrafanaBackupFailed
                  exp_alerts: []

            # c) El backup de Grafana tiene alerta propia y accionable.
            - interval: 1m
              input_series:
                - series: 'node_systemd_unit_state{name="grafana-backup.service",state="failed",type="service"}'
                  values: '1x10'
              alert_rule_test:
                - eval_time: 10m
                  alertname: GrafanaBackupFailed
                  exp_alerts:
                    - exp_labels:
                        name: grafana-backup.service
                        state: failed
                        type: service
                        severity: warning
                      exp_annotations:
                        summary: "Backup de Grafana fallando"
                        description: "grafana-backup.service está en failed desde hace 5 minutos: revisa systemctl status grafana-backup.service y el espacio en /var/backup/grafana."

            # d) fsck failed: alerta propia critical; la genérica la excluye.
            - interval: 1m
              input_series:
                - series: 'node_systemd_unit_state{name="systemd-fsck@dev-vda1.service",state="failed",type="service"}'
                  values: '1x10'
              alert_rule_test:
                - eval_time: 10m
                  alertname: FsckFailed
                  exp_alerts:
                    - exp_labels:
                        name: systemd-fsck@dev-vda1.service
                        state: failed
                        type: service
                        severity: critical
                      exp_annotations:
                        summary: "fsck falló: systemd-fsck@dev-vda1.service"
                        description: "systemd-fsck@dev-vda1.service está en failed desde hace 5 minutos: fsck no pudo verificar o reparar el filesystem. Revisa journalctl -u systemd-fsck@dev-vda1.service y dmesg por errores de I/O o corrupción."
                - eval_time: 10m
                  alertname: SystemdUnitFailed
                  exp_alerts: []
        '';
      in
      pkgs.runCommand "promtool-systemd-alerts"
        {
          # promtool vive en el output cli de pkgs.prometheus en nixpkgs 26.11.
          nativeBuildInputs = [ pkgs.prometheus.cli ];
        }
        ''
          cp ${pkgs.writeText "rules.yaml" rulesYaml} rules.yaml
          cp ${pkgs.writeText "systemd-tests.yaml" systemdTests} systemd-tests.yaml
          promtool test rules systemd-tests.yaml
          mkdir -p $out
        '';
  };
}
