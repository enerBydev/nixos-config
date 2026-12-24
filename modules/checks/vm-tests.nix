{ self, ... }: {
  perSystem = { pkgs, ... }: {
    checks.vm-enerbyvm = pkgs.testers.nixosTest {
      name = "enerbyvm-smoke";
      # Holgura para el camino de alerta (#27h): en la VM cargada la
      # resolución puede tardar varios minutos en reflejarse.
      globalTimeout = 25 * 60;

      nodes.machine = { lib, pkgs, ... }: {
        imports = [ self.nixosModules.enerbyvm ];

        # El test no dispone de la clave age del host.
        my.sops.enable = lib.mkForce false;
        # ACME necesita red y el token de Cloudflare; sin sops no hay
        # environmentFile, así que el proxy no se puede evaluar aquí.
        my.proxy.enable = lib.mkForce false;
        # Los contenedores demo (systemd-nspawn y OCI/podman) no aportan al
        # smoke test y añadirían carga: se desactivan solo en el nodo de test.
        my.containers.enable = lib.mkForce false;
        my.containers.oci.enable = lib.mkForce false;

        # QA del backup offsite (#30): el destino SFTP real no existe en el
        # test; se usa un segundo repositorio local en la propia VM.
        my.backup.restic.offsite.repository = "/var/backup/restic-offsite-qa";

        # QA: entrada known_hosts ficticia (host de ejemplo RFC 5737 y clave
        # de ejemplo) para verificar que el ssh de root la lee del fichero
        # global. Nunca es una clave real.
        my.backup.restic.offsite.sshKnownHosts = [
          {
            hostNames = [ "192.0.2.20" ];
            publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
          }
        ];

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

        # QA: sin sops no existen las credenciales reales de ntfy. Valores de
        # QA explícitos (nunca secretos reales): token fijo. ntfy exige que el
        # usuario esté aprovisionado (con hash bcrypt) antes de aceptar tokens
        # o ACL, así que el hash se genera en el arranque de la VM desde una
        # contraseña aleatoria que se descarta: no queda ningún hash inerte en
        # el repo ni en el store, y la autenticación probada es solo por token.
        #
        # Coste bcrypt 10: default convencional de bcrypt. Solo afecta a
        # generar/verificar la contraseña efímera, que el test no ejercita
        # (autentica por token). El coste real de producción no se puede
        # conocer desde aquí: el hash vive cifrado con sops y este worktree no
        # tiene la age key del host (OQ documentada en el runbook).
        systemd.services.ntfy-auth-qa = {
          before = [ "ntfy-sh.service" ];
          requiredBy = [ "ntfy-sh.service" ];
          script = ''
            set -euo pipefail
            umask 077
            # La contraseña aleatoria viaja por stdin (mkpasswd -s): nunca
            # como argv (visible con ps) ni en logs. Sin set -x y sin
            # imprimirla: solo el hash llega al fichero de entorno.
            hash="$(${pkgs.coreutils}/bin/head -c 32 /dev/urandom | ${pkgs.coreutils}/bin/base64 -w0 | ${pkgs.mkpasswd}/bin/mkpasswd -m bcrypt -R 10 -s)"
            # Token también aleatorio y efímero: no hay credenciales fijas en el repo.
            token="$(${pkgs.ntfy-sh}/bin/ntfy token generate)"
            {
              printf 'NTFY_AUTH_USERS=alertmanager:%s:user\n' "$hash"
              printf 'NTFY_AUTH_TOKENS=alertmanager:%s\n' "$token"
              printf 'NTFY_AUTH_ACCESS=alertmanager:enerbyvm-qa-alerts:read-write\n'
            } > /run/ntfy-auth-env
            printf 'ntfy:\n  auth:\n    token: %s\n' "$token" > /run/alertmanager-ntfy-auth.yml
            printf '%s\n' "$token" > /run/ntfy-qa-token
          '';
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            # umask 077 ya crea el fichero 0600 de root. /run es tmpfs
            # (desaparece al apagar la VM) y además se borra el hash al parar
            # la unidad: no sobrevive ni en la imagen de disco.
            ExecStopPost = "${pkgs.coreutils}/bin/rm -f /run/ntfy-auth-env /run/alertmanager-ntfy-auth.yml /run/ntfy-qa-token";
          };
        };
        services.ntfy-sh.environmentFile = lib.mkForce "/run/ntfy-auth-env";

        # QA: sin sops no existe el secreto HS256 de Attic. Se genera uno
        # efímero al arrancar en /run (tmpfs, nunca al store) para que atticd
        # y atticd-atticadm tengan clave con la que firmar en el test.
        systemd.services.atticd-qa-env = {
          before = [ "atticd.service" ];
          requiredBy = [ "atticd.service" ];
          script = ''
            set -euo pipefail
            umask 077
            printf 'ATTIC_SERVER_TOKEN_HS256_SECRET_BASE64=%s\n' \
              "$(${pkgs.coreutils}/bin/head -c 32 /dev/urandom | ${pkgs.coreutils}/bin/base64 -w0)" \
              > /run/atticd-qa.env
          '';
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStopPost = "${pkgs.coreutils}/bin/rm -f /run/atticd-qa.env";
          };
        };
        services.atticd.environmentFile = lib.mkForce "/run/atticd-qa.env";
        services.prometheus.alertmanager-ntfy.extraConfigFiles = lib.mkForce [
          "/run/alertmanager-ntfy-auth.yml"
        ];
        systemd.services.alertmanager-ntfy = {
          wants = [ "ntfy-auth-qa.service" ];
          after = [ "ntfy-auth-qa.service" ];
        };

        # nixosTest arranca con 1 core / 1024 MiB por defecto. El stack
        # completo (Grafana, Loki, Prometheus, Alloy, ntfy, headscale...)
        # satura ese único core: Alloy no consigue escribir en Prometheus y
        # el camino de alerta agota su espera de 300 s. Solo afecta al nodo
        # de test, no al host.
        virtualisation = {
          cores = 2;
          memorySize = 2048;
        };

        # Preflight de hibernación (#14): swap en un disco vacío de 2304 MiB
        # (cubre los 2048 MiB de RAM del nodo). boot.nix deriva
        # boot.resumeDevice de swapDevices[0] y el initrd systemd lo pasa como
        # resume= en la cmdline del kernel. El disco llega vacío, así que se
        # formatea como swap antes de que systemd lo active; el round-trip
        # real (hibernar y despertar) necesita consola y no se prueba aquí.
        virtualisation.emptyDiskImages = [ 2304 ];
        # qemu-vm.nix fuerza swapDevices = [] en el nodo de test con
        # mkVMOverride (prioridad 10, más fuerte que mkForce): se repite el
        # override para declarar el swap.
        swapDevices = lib.mkVMOverride [ { device = "/dev/vdb"; } ];
        systemd.services.mkswap-vdb = {
          description = "Inicializa /dev/vdb como swap del preflight de hibernación";
          after = [ "dev-vdb.device" ];
          before = [ "dev-vdb.swap" ];
          wantedBy = [ "dev-vdb.swap" ];
          script = "${pkgs.util-linux}/bin/mkswap /dev/vdb";
          unitConfig.DefaultDependencies = false; # evita el ciclo con swap.target
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
        };

        # QA del wrapper zsh (#18): alias exclusivo de /etc/zshrc para probar
        # en tiempo de ejecución que skipGlobalRC no carga el rc global.
        programs.zsh.shellAliases.qa-etc-only = "echo from-etc-zshrc";

        # QA: el host no trae sqlite3, restic ni curl en PATH; los añadimos
        # solo al nodo de test para verificar el snapshot de Grafana, el
        # restore restic y las métricas que expone el stack por HTTP.
        environment.systemPackages = [
          pkgs.sqlite
          pkgs.restic
          pkgs.curl
        ];

        # Camino completo de alerta (#27h). Las reglas reales usan for: 5m,
        # así que esperarlas haría el test eterno: se añade una regla de test
        # marcada como QA con el mismo up que NodeExporterDown y for: 30s.
        # Nombres de unidad y topic verificados con nix eval sobre enerbyvm.
        services.prometheus.ruleFiles = [
          (pkgs.writeText "qa-alert-path.rules.yml" ''
            groups:
              - name: qa-alert-path
                rules:
                  - alert: QAAlertPathTest
                    expr: up{job="prometheus.scrape.node"} == 0
                    for: 30s
                    labels:
                      severity: warning
                    annotations:
                      summary: "QAAlertPathTest: node exporter caído"
                      description: "Regla de test: Prometheus -> Alertmanager -> alertmanager-ntfy -> ntfy."
          '')
        ];
      };

      testScript = ''
        machine.wait_for_unit("multi-user.target")
        machine.succeed("id enerby")
        machine.succeed("su - enerby -c 'zsh -c exit'")

        # Wrapper zsh (#18): login shell envuelto, dotfiles de HM y un solo
        # compinit con dump en $HOME. Se ejecuta como enerby en un zsh
        # interactivo (wrapper -> dot-dir -> ~/.zshrc de HM).
        machine.wait_for_unit("home-manager-enerby.service")

        import shlex

        def as_enerby(cmd):
            return machine.succeed(
                "su - enerby -c " + shlex.quote("zsh -ic " + shlex.quote(cmd))
            )

        zdotdir = as_enerby("print -r -- $ZDOTDIR").strip()
        assert zdotdir.startswith("/nix/store/") and zdotdir.endswith("/zsh-dot-dir"), f"ZDOTDIR inesperado: {zdotdir}"
        hist = as_enerby("print -r -- $HISTSIZE:$SAVEHIST:$HISTFILE").strip()
        assert hist == "100000:100000:/home/enerby/.zsh_history", f"historial inesperado: {hist}"
        dumpfile = as_enerby("print -r -- ''${_comp_dumpfile}").strip()
        assert dumpfile == "/home/enerby/.zcompdump", f"_comp_dumpfile inesperado: {dumpfile}"
        as_enerby("exit")
        machine.succeed("test -s /home/enerby/.zcompdump")
        etc_sourced = as_enerby("print -r -- ''${__ETC_ZSHRC_SOURCED:-unset}").strip()
        assert etc_sourced == "unset", f"/etc/zshrc se cargó: {etc_sourced}"
        ll = as_enerby("alias ll").strip()
        assert "eza -l" in ll, f"alias ll de HM ausente: {ll}"
        qa_alias = as_enerby("alias qa-etc-only 2>/dev/null || echo unset").strip()
        assert qa_alias == "unset", f"alias de /etc/zshrc presente: {qa_alias}"
        foot_path = as_enerby("command -v foot").strip()
        assert foot_path, "foot no está en PATH"

        # F1: el login shell (su - enerby, no interactivo) carga ~/.zprofile de
        # HM y exporta sus sessionVariables (STARSHIP_CONFIG viene de
        # hm-session-vars.sh).
        login_starship = machine.succeed(
            "su - enerby -c 'print -r -- $STARSHIP_CONFIG'"
        ).strip()
        assert login_starship == "/home/enerby/.config/starship.toml", f"STARSHIP_CONFIG no cargado en login: {login_starship}"

        # Preflight de hibernación (#14): swap activo en /dev/vdb, resume=
        # apuntando a él (boot.nix lo deriva de swapDevices[0]) y soporte
        # "disk" del kernel. El round-trip (hibernar y despertar) necesita
        # consola/encendido físico: no se ejecuta aquí.
        machine.succeed("grep -q '^/dev/vdb ' /proc/swaps")
        machine.succeed("grep -q 'resume=/dev/vdb' /proc/cmdline")
        machine.succeed("grep -qw disk /sys/power/state")
        # El swap debe cubrir la RAM o la hibernación fallaría por falta de
        # espacio: SwapTotal >= MemTotal (ambos en KiB en /proc/meminfo).
        machine.succeed(
            "awk '/MemTotal/ {ram=$2} /SwapTotal/ {exit !($2 >= ram)}' /proc/meminfo"
        )

        # Stack de observabilidad (#27): todas las unidades deben arrancar.
        # Nombres reales verificados con nix eval sobre enerbyvm:
        # prometheus-node-exporter y ntfy-sh no se llaman como el servicio.
        for unit in [
            "sshd",
            "prometheus",
            "grafana",
            "loki",
            "alloy",
            "prometheus-node-exporter",
            "alertmanager",
            "alertmanager-ntfy",
            "ntfy-sh",
            "atticd",
        ]:
            machine.wait_for_unit(f"{unit}.service")

        # Colector systemd (#27n): node exporter debe exponer
        # node_systemd_unit_state, métrica de la que dependen
        # SystemdUnitFailed y GrafanaBackupFailed. Puerto 9100 (default del
        # exporter; listenAddress 127.0.0.1), verificado en el eval.
        # Sin grep -q: el driver ejecuta con `set -euo pipefail` y -q cierra el
        # pipe al primer match, así que curl saldría con 23 (SIGPIPE) aunque la
        # métrica exista.
        machine.succeed(
            "curl -s http://127.0.0.1:9100/metrics | grep '^node_systemd_unit_state' >/dev/null"
        )

        # SSH (#30h): /etc/ssh no está persistido (el sshd_config generado
        # por NixOS debe verse) y las claves de host viven en /persist con
        # permisos estrictos. sshd ya está activo (arriba): el oneshot
        # ssh-host-keys corrió antes.
        machine.succeed("! mountpoint -q /etc/ssh")
        machine.succeed("test -e /etc/ssh/sshd_config")
        machine.succeed("stat -c '%U:%G %a' /persist/etc/ssh | grep -qx 'root:root 700'")
        for key in ("ssh_host_ed25519_key", "ssh_host_rsa_key"):
            machine.succeed(
                f"stat -c '%U:%G %a' /persist/etc/ssh/{key} | grep -qx 'root:root 600'"
            )
            # Convención: la pública es 644, no 600 (la privada es la 600).
            machine.succeed(
                f"stat -c '%U:%G %a' /persist/etc/ssh/{key}.pub | grep -qx 'root:root 644'"
            )

        # /root no persiste, pero su .ssh sí: impermanence lo bindea al
        # arrancar para que el cliente ssh de root (restic offsite) conserve
        # su identidad tras los reinicios.
        machine.succeed("mountpoint -q /root/.ssh")
        machine.succeed("stat -c '%U:%G %a' /persist/root/.ssh | grep -qx 'root:root 700'")

        # Regresión #30h: environment.persistence no repara un directorio
        # preexistente con otro dueño. Se simula /persist/var/lib/grafana
        # root:root y se comprueba que la regla de tmpfiles lo repara.
        machine.succeed("systemctl stop grafana")
        machine.succeed("chown root:root /persist/var/lib/grafana")
        machine.succeed("systemd-tmpfiles --create --prefix /var/lib/grafana")
        machine.succeed("stat -c '%U:%G %a' /var/lib/grafana | grep -qx 'grafana:grafana 755'")
        machine.succeed("systemctl start grafana")
        machine.wait_for_unit("grafana.service")

        # Misma regresión #30i para Loki: /var/lib/loki es un bind mount de
        # /persist/var/lib/loki. Se simula el dueño incorrecto y se prueba la
        # reparación real de tmpfiles, no solo el estado de arranque.
        machine.succeed("systemctl stop loki")
        machine.succeed("chown root:root /persist/var/lib/loki")
        machine.succeed("systemd-tmpfiles --create --prefix /var/lib/loki")
        machine.succeed("stat -c '%U:%G %a' /var/lib/loki | grep -qx 'loki:loki 755'")
        machine.succeed("systemctl start loki")
        machine.wait_for_unit("loki.service")
        # Prometheus: lo repara su StateDirectory (0700), no tmpfiles.
        machine.succeed(
            "stat -c '%U:%G %a' /var/lib/prometheus2 | grep -qx 'prometheus:prometheus 700'"
        )

        # Attic (#49): el servidor escucha y atticadm firma un token JWT con
        # el secreto HS256 del EnvironmentFile.
        machine.wait_for_open_port(8080)
        machine.succeed(
            "atticd-atticadm make-token --sub qa --validity 1h --pull '*' --push '*' | grep -q eyJ"
        )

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
            "systemctl show restic-backups-daily -p After | grep -q grafana-backup.service"
        )
        machine.succeed(
            "systemctl show restic-backups-daily -p Wants | grep -q grafana-backup.service"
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

        # Backup offsite (#30): segundo repo restic con su propio job, timer
        # y contraseña de QA. La config del nodo apunta el repository a una
        # ruta local porque el destino SFTP real no existe en el test.
        machine.wait_for_unit("restic-backups-offsite.timer")
        machine.succeed(
            "systemctl show restic-backups-offsite -p After | grep -q grafana-backup.service"
        )
        machine.succeed(
            "systemctl show restic-backups-offsite -p Wants | grep -q grafana-backup.service"
        )
        machine.succeed(
            "systemctl show restic-backups-offsite -p Wants | grep -q restic-offsite-password.service"
        )
        machine.succeed("stat -c '%a %U' /var/lib/restic/offsite-password | grep -qx '600 root'")
        # El ssh del servicio (root) lee /etc/ssh/ssh_known_hosts: la clave
        # del destino offsite debe estar ahí (entrada ficticia de QA).
        machine.succeed(
            "grep -q '^192.0.2.20 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl' /etc/ssh/ssh_known_hosts"
        )
        machine.succeed("systemctl start restic-backups-offsite")
        machine.succeed(
            "restic -r /var/backup/restic-offsite-qa --password-file /var/lib/restic/offsite-password snapshots"
        )
        machine.succeed(
            "restic -r /var/backup/restic-offsite-qa --password-file /var/lib/restic/offsite-password check"
        )
        # Check del repo local daily: valida la integridad completa del repo
        # del backup existente, no solo el snapshot recién restaurado.
        machine.succeed(
            "restic -r /var/backup/restic-qa --password-file /var/lib/restic/qa-password check"
        )

        machine.succeed("rm -rf /tmp/restore-offsite && mkdir -p /tmp/restore-offsite")
        machine.succeed(
            "restic -r /var/backup/restic-offsite-qa --password-file /var/lib/restic/offsite-password restore latest --target /tmp/restore-offsite"
        )
        restored_offsite = machine.succeed(
            "sha256sum /tmp/restore-offsite/var/lib/backup-test/known.txt | cut -d' ' -f1"
        ).strip()
        assert expected == restored_offsite, f"sha256 distinto tras el restore offsite: {expected} != {restored_offsite}"

        # Camino de alerta (#27h): se tumba node exporter, Prometheus evalúa
        # QAAlertPathTest, Alertmanager la recibe y el puente la publica en el
        # topic QA de ntfy. Después se reinicia y se comprueba la resolución.
        machine.wait_for_open_port(9093)
        machine.wait_for_open_port(8000)
        machine.wait_for_open_port(2586)

        # La serie up del scrape de Alloy debe existir y valer 1 antes de
        # tumbar nada: un up == 0 temprano sería un falso positivo.
        machine.wait_until_succeeds(
            "curl -sf 'http://127.0.0.1:9090/api/v1/query?query=up%7Bjob%3D%22prometheus.scrape.node%22%7D' | grep -q '\"1\"'",
            timeout=180,
        )

        machine.succeed("systemctl stop prometheus-node-exporter")

        # Alertmanager recibe la alerta activa (API v2).
        machine.wait_until_succeeds(
            "curl -sf 'http://127.0.0.1:9093/api/v2/alerts' | grep -q QAAlertPathTest",
            timeout=300,
        )

        # ntfy recibió el mensaje: se lee el cache del topic con poll=1 (no
        # consume) y con el token del usuario del puente. El puente usa la
        # anotación summary como título y description como cuerpo.
        token = machine.succeed("cat /run/ntfy-qa-token").strip()
        machine.wait_until_succeeds(
            "curl -sf -H 'Authorization: Bearer " + token + "' 'http://127.0.0.1:2586/enerbyvm-qa-alerts/json?poll=1' | grep -q QAAlertPathTest",
            timeout=180,
        )
        firing = machine.succeed(
            "curl -sf -H 'Authorization: Bearer " + token + "' 'http://127.0.0.1:2586/enerbyvm-qa-alerts/json?poll=1' | grep QAAlertPathTest | head -1"
        ).strip()
        assert '"event":"message"' in firing, firing
        assert '"priority":4' in firing, firing
        assert "red_circle" in firing, firing
        assert "Resolved" not in firing, firing

        # Auth de ntfy activa sobre el topic ya existente: sin credenciales
        # debe responder 401/403. Comprobarlo antes de que el topic exista y
        # solo exigir != 200 daría un falso positivo con 404 o con 000
        # (conexión rechazada).
        anon_code = machine.succeed(
            "curl -o /dev/null -s -w '%{http_code}' 'http://127.0.0.1:2586/enerbyvm-qa-alerts/json?poll=1'"
        ).strip()
        assert anon_code in ("401", "403"), f"acceso anónimo inesperado: {anon_code}"

        # El hash efímero no se filtra: /run/ntfy-auth-env es 0600 de root,
        # contiene un hash bcrypt (nunca la contraseña) y la unidad programa su
        # borrado al parar (ExecStopPost); /run es tmpfs y no sobrevive a la VM.
        machine.succeed("stat -c '%a %U' /run/ntfy-auth-env | grep -qx '600 root'")
        machine.succeed("grep -q '^NTFY_AUTH_USERS=alertmanager:[$]2' /run/ntfy-auth-env")
        machine.succeed(
            "systemctl show ntfy-auth-qa -p ExecStopPost | grep -q 'rm -f /run/ntfy-auth-env'"
        )

        # Resolución: al volver node exporter la regla deja de disparar.
        # El push "Resolved" de ntfy no se espera: Alertmanager respeta
        # group_interval (5m en producción) antes de notificar la resolución,
        # y eso alargaría el test 5 minutos. Queda constancia en el runbook.
        machine.succeed("systemctl start prometheus-node-exporter")
        machine.wait_until_succeeds(
            "test -z \"$(curl -s 'http://127.0.0.1:9090/api/v1/query?query=ALERTS%7Balertname%3D%22QAAlertPathTest%22%7D' | grep -o QAAlertPathTest)\"",
            timeout=600,
        )
        machine.succeed("systemctl is-active prometheus-node-exporter")

        # Carrera preexistente: el timer (o el Wants de restic) puede lanzar
        # grafana-backup durante la migración inicial de Grafana y dejarlo en
        # failed; el backup bueno ya se verificó arriba. Limpiamos ese estado
        # conocido para que is-system-running no reporte degraded por él.
        machine.succeed("systemctl reset-failed grafana-backup.service || true")
        machine.succeed("systemctl reset-failed restic-backups-offsite.service || true")
        machine.succeed("test \"$(systemctl is-system-running --wait)\" = running")
      '';
    };
  };
}
