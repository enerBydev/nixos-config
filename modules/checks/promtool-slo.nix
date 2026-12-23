{ self, lib, ... }: {
  perSystem = { pkgs, ... }: {
    # Test permanente de las reglas SLO (#41c): la semántica de warm-up
    # (count_over_time como puerta del burn rate) se validó a mano con
    # promtool y este check la fija para que no se rompa al tocar las reglas.
    #
    # Las reglas se leen de la configuración evaluada de enerbyvm, no de una
    # copia: si el módulo cambia, el test cambia con él. El módulo de nixpkgs
    # concatena services.prometheus.rules en un único fichero YAML, así que
    # aquí se hace lo mismo.
    checks.promtool-slo-tests =
      let
        rulesYaml = lib.concatMapStringsSep "\n" (
          rule: if builtins.typeOf rule == "path" then builtins.readFile rule else rule
        ) self.nixosConfigurations.enerbyvm.config.services.prometheus.rules;

        # Casos (intervalo 1m = scrape_interval por defecto de las sondas):
        #   a) arranque en frío (10m de fallos): no disparan.
        #   b) ventana caliente y sana (1h/6h de 1): no disparan.
        #   c) ventana caliente con caídas: SloFastBurn dispara.
        #   d) ventana de 6h caliente con caídas: SloSlowBurn dispara.
        # La notación "NxM" de promtool repite N M+1 veces en total.
        sloTests = ''
          rule_files:
            - rules.yaml
          evaluation_interval: 1m
          tests:
            # a) 10m de probe_success=0: el ratio es 0 pero count_over_time
            # solo ve 11 muestras, así que el burn rate no juzga todavía.
            - interval: 1m
              input_series:
                - series: 'probe_success{job="blackbox", instance="http://127.0.0.1:3000/api/health"}'
                  values: '0x10'
              alert_rule_test:
                - eval_time: 10m
                  alertname: SloFastBurn
                  exp_alerts: []
                - eval_time: 10m
                  alertname: SloSlowBurn
                  exp_alerts: []

            # b) 1h y 6h de probe_success=1 con ventana completa: sano.
            - interval: 1m
              input_series:
                - series: 'probe_success{job="blackbox", instance="http://127.0.0.1:3000/api/health"}'
                  values: '1x360'
              alert_rule_test:
                - eval_time: 60m
                  alertname: SloFastBurn
                  exp_alerts: []
                - eval_time: 360m
                  alertname: SloSlowBurn
                  exp_alerts: []

            # c) 1h sana y luego 10m caídos: ratio_1h = 0.9 < 0.99 y
            # count_1h = 60 > 50 desde el minuto 61; con for: 5m dispara en 66m.
            - interval: 1m
              input_series:
                - series: 'probe_success{job="blackbox", instance="http://127.0.0.1:3000/api/health"}'
                  values: '1x60 0x10'
              alert_rule_test:
                - eval_time: 66m
                  alertname: SloFastBurn
                  exp_alerts:
                    - exp_labels:
                        instance: http://127.0.0.1:3000/api/health
                        job: blackbox
                        severity: critical
                        slo: probe_availability
                      exp_annotations:
                        summary: "Fast burn del SLO de disponibilidad: http://127.0.0.1:3000/api/health"
                        description: "La disponibilidad de http://127.0.0.1:3000/api/health en 1h es 0.9 (objetivo >= 0.99)."

            # d) 6h sanas y 2 fallos: ratio_6h = 357/360 < 0.995 y
            # count_6h = 360 > 300; con for: 30m dispara en 392m.
            - interval: 1m
              input_series:
                - series: 'probe_success{job="blackbox", instance="http://127.0.0.1:3000/api/health"}'
                  values: '1x360 0x2 1x40'
              alert_rule_test:
                - eval_time: 392m
                  alertname: SloSlowBurn
                  exp_alerts:
                    - exp_labels:
                        instance: http://127.0.0.1:3000/api/health
                        job: blackbox
                        severity: warning
                        slo: probe_availability
                      exp_annotations:
                        summary: "Slow burn del SLO de disponibilidad: http://127.0.0.1:3000/api/health"
                        description: "La disponibilidad de http://127.0.0.1:3000/api/health en 6h es 0.9916666666666667 (objetivo >= 0.995)."
        '';
      in
      pkgs.runCommand "promtool-slo-tests"
        {
          # promtool vive en el output cli de pkgs.prometheus en nixpkgs 26.11.
          nativeBuildInputs = [ pkgs.prometheus.cli ];
        }
        ''
          cp ${pkgs.writeText "rules.yaml" rulesYaml} rules.yaml
          cp ${pkgs.writeText "slo-tests.yaml" sloTests} slo-tests.yaml
          promtool test rules slo-tests.yaml
          mkdir -p $out
        '';
  };
}
