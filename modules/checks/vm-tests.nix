{ self, ... }: {
  perSystem = { pkgs, ... }: {
    checks.vm-enerbyvm = pkgs.testers.nixosTest {
      name = "enerbyvm-smoke";
      globalTimeout = 15 * 60;

      nodes.machine = { lib, pkgs, ... }: {
        imports = [ self.nixosModules.enerbyvm ];

        # El test no dispone de la clave age del host.
        my.sops.enable = lib.mkForce false;

        # El marco de test aporta su propio pkgs y prohíbe definir nixpkgs.config.
        # Reutilizamos el pkgs del host (que ya lleva la política de unfree) y
        # vaciamos nixpkgs.config para satisfacer esa restricción.
        nixpkgs.pkgs = lib.mkForce self.nixosConfigurations.enerbyvm.pkgs;
        nixpkgs.config = lib.mkForce { };

        # QA: sin sops no existen /run/secrets/* y Grafana expande
        # $__file{...} al arrancar, así que no llegaría a estar activa.
        # Valores de QA explícitos, nunca secretos reales.
        services.grafana.settings.security.admin_password = lib.mkForce "qa-admin-password";
        services.grafana.settings.security.secret_key = lib.mkForce "qa-secret-key";

        # QA: el host no trae sqlite3 ni restic en PATH; los añadimos solo al
        # nodo de test para verificar el snapshot de Grafana y el restore restic.
        environment.systemPackages = [
          pkgs.sqlite
          pkgs.restic
        ];
      };

      testScript = ''
        machine.wait_for_unit("multi-user.target")
        machine.succeed("id enerby")
        machine.succeed("su - enerby -c 'zsh -c exit'")

        # Stack de observabilidad (#27): todas las unidades deben arrancar.
        for unit in ["prometheus", "grafana", "loki", "alloy", "ntfy-sh"]:
            machine.wait_for_unit(f"{unit}.service")

        # El timer de backup diario debe quedar programado en el arranque.
        machine.wait_for_unit("grafana-backup.timer")
        machine.succeed("systemctl list-timers --all --no-pager | grep -q grafana-backup.timer")

        # Grafana migra la base en el primer arranque y sqlite3 .backup falla
        # con "database is locked" mientras dura. Esperamos al final de la
        # migración del almacenamiento unificado y reintentamos por si acaso.
        machine.wait_until_succeeds(
            "journalctl -u grafana -b --no-pager | grep -q 'unifiedstorage-migrator.*migrations completed'"
        )
        machine.wait_until_succeeds("systemctl start grafana-backup.service")

        # Snapshot SQLite consistente y no vacío.
        snapshot = machine.succeed("ls -t /var/backup/grafana/grafana-*.db | head -1").strip()
        machine.succeed(f"test -s {snapshot}")

        # Integridad del snapshot si la VM trae sqlite3 en PATH.
        if machine.succeed("command -v sqlite3 || true").strip():
            machine.succeed(f"sqlite3 {snapshot} 'PRAGMA integrity_check;' | grep -qx ok")

        # Backup restic (#30): timer programado, job ejecutado con éxito y
        # restore verificado por sha256 del archivo de prueba.
        machine.wait_for_unit("restic-backups-daily.timer")
        # La copia de restic incluye /var/backup/grafana y debe ordenarse tras
        # el backup de Grafana (nombres reales de unidad).
        machine.succeed(
            "systemctl show restic-backups-daily -p After -p Wants | grep -q grafana-backup.service"
        )
        machine.succeed("systemctl start restic-backups-daily")
        machine.succeed(
            "restic -r /var/backup/restic-qa --password-file /var/lib/restic/qa-password snapshots"
        )

        expected = machine.succeed(
            "sha256sum /var/lib/backup-test/known.txt | cut -d' ' -f1"
        ).strip()
        machine.succeed("rm -rf /tmp/restore && mkdir -p /tmp/restore")
        machine.succeed(
            "restic -r /var/backup/restic-qa --password-file /var/lib/restic/qa-password restore latest --target /tmp/restore"
        )
        restored = machine.succeed(
            "sha256sum /tmp/restore/var/lib/backup-test/known.txt | cut -d' ' -f1"
        ).strip()
        assert expected == restored, f"sha256 distinto tras el restore: {expected} != {restored}"

        # El snapshot de Grafana viaja en la misma copia: tras el restore debe
        # estar presente y ser una base SQLite íntegra.
        restored_grafana = machine.succeed(
            "ls /tmp/restore/var/backup/grafana/grafana-*.db"
        ).strip()
        machine.succeed(f"test -s {restored_grafana}")
        machine.succeed(
            f"sqlite3 {restored_grafana} 'PRAGMA integrity_check;' | grep -qx ok"
        )

        machine.succeed("systemctl is-system-running --wait")
      '';
    };
  };
}
