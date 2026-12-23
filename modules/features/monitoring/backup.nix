_: {
  flake.nixosModules.monitoring-backup =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # Ruta real de la base: desde Grafana 13 vive en
      # ${config.services.grafana.dataDir}/data/grafana.db, no en la raíz de
      # dataDir. Se deriva de la opción para no hardcodearla.
      databasePath = config.services.grafana.settings.database.path;
      backupDir = "/var/backup/grafana";
      retentionDays = 7;
    in
    {
      # Backup local de Grafana: copia consistente de SQLite (sin parar el
      # servicio) y retención de 7 días. No requiere servidor externo.
      systemd.tmpfiles.rules = [
        "d ${backupDir} 0700 root root -"
      ];

      systemd.services.grafana-backup = {
        description = "Backup de la base SQLite de Grafana";
        # Sin ConditionPathExists: si la base no existe, el servicio falla de
        # forma visible (systemctl status) en vez de quedar desactivado en
        # silencio para siempre.
        serviceConfig = {
          Type = "oneshot";
          # El snapshot de sqlite3 hereda este umask: solo root puede leerlo.
          UMask = "0077";
          ExecStart = pkgs.writeShellScript "grafana-backup" ''
            set -euo pipefail

            db=${lib.escapeShellArg (toString databasePath)}
            dir=${lib.escapeShellArg backupDir}
            snapshot="$dir/grafana-$(${pkgs.coreutils}/bin/date +%F).db"
            partial="$snapshot.partial"

            if [ ! -f "$db" ]; then
              echo "grafana-backup: no existe la base $db" >&2
              exit 1
            fi

            ${pkgs.coreutils}/bin/rm -f "$partial"
            trap '${pkgs.coreutils}/bin/rm -f "$partial"' EXIT
            # .timeout 60000 (ms): si Grafana tiene la base bloqueada
            # (migración o escrituras), sqlite3 espera hasta 60 s en vez de
            # fallar al instante con SQLITE_BUSY. .backup es consistente en
            # caliente; el mv final es atómico.
            ${pkgs.sqlite}/bin/sqlite3 "$db" ".timeout 60000" ".backup '$partial'"
            ${pkgs.coreutils}/bin/mv -f "$partial" "$snapshot"
            trap - EXIT

            # Retención explícita: borra snapshots con más de 7 días.
            ${pkgs.findutils}/bin/find "$dir" -type f -name 'grafana-*.db' \
              -mtime +${toString retentionDays} -delete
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
