{ ... }: {
  flake.nixosModules.monitoring-backup = { pkgs, ... }: {
    # Backup local de Grafana: copia consistente de SQLite (sin parar el
    # servicio) y retención de 7 días. No requiere servidor externo.
    systemd.services.grafana-backup = {
      description = "Backup de la base SQLite de Grafana";
      unitConfig.ConditionPathExists = "/var/lib/grafana/grafana.db";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = pkgs.writeShellScript "grafana-backup" ''
          set -euo pipefail
          ${pkgs.coreutils}/bin/install -d -m 0700 /var/backup/grafana
          ${pkgs.sqlite}/bin/sqlite3 /var/lib/grafana/grafana.db \
            ".backup '/var/backup/grafana/grafana-$(${pkgs.coreutils}/bin/date +%F).db'"
          ${pkgs.findutils}/bin/find /var/backup/grafana -type f -name 'grafana-*.db' -mtime +7 -delete
        '';
      };
    };

    systemd.timers.grafana-backup = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "daily";
        Persistent = true;
        RandomizedDelaySec = "15m";
      };
    };
  };
}
