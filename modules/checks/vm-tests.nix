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

        # QA: el host no trae sqlite3 en PATH; lo añadimos solo al nodo de
        # test para poder verificar la integridad del snapshot del backup.
        environment.systemPackages = [ pkgs.sqlite ];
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

        machine.succeed("systemctl is-system-running --wait")
      '';
    };
  };
}
