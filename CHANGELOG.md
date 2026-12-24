# Changelog

## [0.11.0](https://github.com/enerBydev/nixos-config/compare/v0.10.1...v0.11.0) (2026-12-24)


### Features

* **backup:** add verified restic offsite repository with env-injected target ([39c9607](https://github.com/enerBydev/nixos-config/commit/39c9607aa6d3e47cfa76371106c04a833cdc5214))
* **secrets:** scope sops recipients and secret files per host ([081f132](https://github.com/enerBydev/nixos-config/commit/081f1328ee61882cbf6c13a0ab0aaf5c70853fe6))
* **wrappers:** add native zsh and foot wrappers with smoke tests ([ba2b9ac](https://github.com/enerBydev/nixos-config/commit/ba2b9acd268a9fb653cd2fc07917692cc70199ff))


### Bug Fixes

* **audit:** close remaining findings and add audit mapping ([a0ec2e5](https://github.com/enerBydev/nixos-config/commit/a0ec2e5b82359220e3bca9c11f7c5969de943664))
* **wrappers:** pin HM zsh only when system zsh is the wrapper ([8c718cd](https://github.com/enerBydev/nixos-config/commit/8c718cd00910f96807d4029236b8834553c2fd88))

## [0.11.0](https://github.com/enerBydev/nixos-config/compare/v0.10.1...v0.11.0) (2026-12-24)

### Features

* **backup:** add verified restic offsite repository with env-injected target ([39c9607](https://github.com/enerBydev/nixos-config/commit/39c9607))
* **secrets:** scope sops recipients and secret files per host ([081f132](https://github.com/enerBydev/nixos-config/commit/081f132))
* **wrappers:** add native zsh and foot wrappers with smoke tests ([ba2b9ac](https://github.com/enerBydev/nixos-config/commit/ba2b9ac))

### Bug Fixes

* **attic:** update enerby cache public key ([5cbffcc](https://github.com/enerBydev/nixos-config/commit/5cbffcc))
* **audit:** close remaining findings and add audit mapping ([a0ec2e5](https://github.com/enerBydev/nixos-config/commit/a0ec2e5))
* **wrappers:** pin HM zsh only when system zsh is the wrapper ([8c718cd](https://github.com/enerBydev/nixos-config/commit/8c718cd))

### Documentation

* **docs:** update docs submodule (containers runbook) ([89fb36d](https://github.com/enerBydev/nixos-config/commit/89fb36d))
# Changelog

## [0.10.1](https://github.com/enerBydev/nixos-config/compare/v0.10.0...v0.10.1) (2026-12-24)


### Bug Fixes

* **attic:** update enerby cache public key ([5cbffcc](https://github.com/enerBydev/nixos-config/commit/5cbffcc3f51c5b5d34c128adde6cc0970c70334a))

## [0.10.0](https://github.com/enerBydev/nixos-config/compare/v0.9.0...v0.10.0) (2026-12-24)


### Features

* **microvm:** add eval-only microvm.nix spike module ([ce885ea](https://github.com/enerBydev/nixos-config/commit/ce885eacd4eb271a0e8a1003f25d723d5bf038b0))


### CI

* validate terranix config with tofu in flake-check ([458ef6d](https://github.com/enerBydev/nixos-config/commit/458ef6d975dc1ffc5bb5861ffda7093c580698e5))

## [0.9.0](https://github.com/enerBydev/nixos-config/compare/v0.8.0...v0.9.0) (2026-12-24)


### Features

* **containers:** add oci-containers demo with podman for enerbyvm ([9999953](https://github.com/enerBydev/nixos-config/commit/9999953be7ae2915cdadb3ca6539969ee1f87032))


### Documentation

* **infra:** correct S3 credentials comment in synaptic terranix module ([46ea499](https://github.com/enerBydev/nixos-config/commit/46ea499f5989974a009d274af60f5b42ad6fd987))

## [0.8.0](https://github.com/enerBydev/nixos-config/compare/v0.7.0...v0.8.0) (2026-12-24)


### Features

* **containers:** add declarative nixos container demo for enerbyvm ([66a3e9e](https://github.com/enerBydev/nixos-config/commit/66a3e9ef3983ea5f92f753d366dfb85f27519b83))
* **enerbyvm:** add disko template for declarative install ([ea6f800](https://github.com/enerBydev/nixos-config/commit/ea6f800d42f844a11a7f9b0c5d9eea4f12ce2619)), closes [#32](https://github.com/enerBydev/nixos-config/issues/32)
* **nixpkgs:** add nixpkgs-unstable allowlist overlay ([caf21cb](https://github.com/enerBydev/nixos-config/commit/caf21cb220e0b49f6b2ba9b3430e17d4f2b2c785)), closes [#13](https://github.com/enerBydev/nixos-config/issues/13)

## [0.7.0](https://github.com/enerBydev/nixos-config/compare/v0.6.0...v0.7.0) (2026-12-23)


### Features

* **dns:** declarar enerby.dev con octoDNS y script de sync ([a2277a1](https://github.com/enerBydev/nixos-config/commit/a2277a1cf370800220f0d0b7e57d8e153de389bc))
* **hosts:** parametrizar IP de LAN y UUIDs por entorno para despliegue impuro ([388e941](https://github.com/enerBydev/nixos-config/commit/388e941a0887e6c9618af6fa55fe6b3d85d796ec))


### Bug Fixes

* **home:** backup existing files instead of clobbering on HM activation ([55cb840](https://github.com/enerBydev/nixos-config/commit/55cb8408c18c0458818a9508e0244cb3c7809c35))
* **home:** use enerBydev numeric noreply email ([47e45b7](https://github.com/enerBydev/nixos-config/commit/47e45b73b6eb0ade9f524280da21d0fb15de3bd3))

## [0.6.0](https://github.com/enerBydev/nixos-config/compare/v0.5.0...v0.6.0) (2026-12-23)


### Features

* **atticd:** perfil de producción con PostgreSQL y S3\n\n- Opciones my.atticd.database/databaseUrl, storage y s3.{endpoint,bucket,\n  region,credentialsFile}; los defaults de QA (SQLite + local) no cambian.\n- enerbyservice activa Attic con PostgreSQL + S3 y placeholders\n  documentados. Assertions: URL postgresql:// y S3 completo con\n  credentialsFile absoluto.\n- credentialsFile se añade como EnvironmentFile de atticd (fuera del\n  store, vía sops u otro gestor); el secreto HS256 sigue igual.\n- Runbook binary-cache: perfil de producción y lo que falta (credenciales,\n  bucket, PostgreSQL, despliegue).\n\nVerificado: enerbyservice evalúa su toplevel, el drvPath de enerbyvm no\ncambia (jcr5hdpgi9hbsgn5c4lgfrmy206cs77n) y\nnix flake check --all-systems --no-build pasa. ([9d0abe3](https://github.com/enerBydev/nixos-config/commit/9d0abe3713eb7fa7b5e91a0cab4e695123c020cc))
* **dev:** add default devShell with project tooling ([e96e1de](https://github.com/enerBydev/nixos-config/commit/e96e1de408d3f06818ef1216bac91ab65fcad8f4))
* **impermanence:** ampliar el wipe dirigido de enerbyvm a /var/cache ([745c164](https://github.com/enerBydev/nixos-config/commit/745c164e77db810dfd80c3fce079d992d24cd721))
* **impermanence:** enable scoped stage-1 wipe on enerbyvm for QA ([9ee1060](https://github.com/enerBydev/nixos-config/commit/9ee10601a5c9aa0c722d3af8cd4a48c1b2705aaa))


### Bug Fixes

* **monitoring:** habilitar WAL en Grafana y esperar lock en backup SQLite\n\nEl backup diario (.backup) competía con las escrituras de Grafana y\nproducía 'database is locked (5) (SQLITE_BUSY)'. database.wal = true\n(opción de Grafana 13) deja leer mientras se escribe, y .timeout 60000\nhace que sqlite3 espere en vez de fallar si aún hay contención.\n\nVM test con KVM: SQLITE_BUSY pasa de 8/14 a 3, todos en el arranque de\nGrafana antes del backup; PRAGMA integrity_check sigue en ok tanto en el\nsnapshot como tras el restore de restic. Ref [#27](https://github.com/enerBydev/nixos-config/issues/27)s. ([f69960c](https://github.com/enerBydev/nixos-config/commit/f69960c02f90b8bdea772f24bfbfcf412f28a176))
* **monitoring:** inhibir SystemdUnitFailed cuando GrafanaBackupFailed está activa ([385c2bd](https://github.com/enerBydev/nixos-config/commit/385c2bdf7e75149e71c7c0d78ff8097f24825901))


### Documentation

* **planning:** sync issue system, roadmap and child backlog ([f31a343](https://github.com/enerBydev/nixos-config/commit/f31a34398432b312f4856c002404cfb39581eb90))


### Tests

* **monitoring:** acotar el for de SystemdUnitFailed a 5m con un caso a 5m ([e1c6854](https://github.com/enerBydev/nixos-config/commit/e1c6854009cba647ef3110529b1a1d2093852229))

## [0.5.0](https://github.com/enerBydev/nixos-config/compare/v0.4.0...v0.5.0) (2026-12-23)


### Features

* **mesh:** enable Tailscale SSH declaratively ([7ec2590](https://github.com/enerBydev/nixos-config/commit/7ec2590efc771c7578a31dea7ed3df664a2da753))

## [0.4.0](https://github.com/enerBydev/nixos-config/compare/v0.3.0...v0.4.0) (2026-12-23)


### Features

* **backup:** add optional offsite restic repository ([340e6db](https://github.com/enerBydev/nixos-config/commit/340e6dbea4b59a94f19632acbace70cbea4fc2f3))
* **monitoring:** habilitar colector systemd y alertas de unidades ([0a4813c](https://github.com/enerBydev/nixos-config/commit/0a4813ce9f6ae5db8c26354ddb944496276c2fdd))


### Bug Fixes

* **backup:** assert offsite options unconditionally and stagger timers ([c72efc5](https://github.com/enerBydev/nixos-config/commit/c72efc5b9a7f0c1ff0631c35bacb44197a4ff268))
* **monitoring:** acotar SystemdUnitFailed y probar el colector systemd ([047a54b](https://github.com/enerBydev/nixos-config/commit/047a54bcb6b7b0ac9c3f136d10c7bf56616efcb7))
* **monitoring:** alertar fsck con FsckFailed y fijar el filtro systemd con promtool ([11c5a6c](https://github.com/enerBydev/nixos-config/commit/11c5a6c86be317c2c9d8890ed8022d48c5916319))


### Tests

* **hibernation:** add swap and resume preflight to the VM test ([7316b8c](https://github.com/enerBydev/nixos-config/commit/7316b8cef89156dfbb8f2970093fa6ca4512efbe))
* **monitoring:** fija el for de SystemdUnitFailed con un caso a 4m ([00f2b90](https://github.com/enerBydev/nixos-config/commit/00f2b9050b0ed9942c3cc1f6406e50fa860ceff4))

## [0.3.0](https://github.com/enerBydev/nixos-config/compare/v0.2.0...v0.3.0) (2026-12-23)


### Features

* **builders:** add remote builder module and runbook ([6033cf7](https://github.com/enerBydev/nixos-config/commit/6033cf7433e55d546ae77e840b2e7ef4be1e7639))
* **deploy:** añadir hive Colmena para enerbyvm ([6320c2e](https://github.com/enerBydev/nixos-config/commit/6320c2e5d3acc919e132ec33fb1b0484a67cfc07))
* **headscale:** regla SSH en la política y runbook de Tailscale SSH ([a2f0eb9](https://github.com/enerBydev/nixos-config/commit/a2f0eb9e5e44ba08ef5800f586d5f2a424d47433))
* **impermanence:** wipe dirigido del root en stage-1 ([7e23a16](https://github.com/enerBydev/nixos-config/commit/7e23a167a0a7f5ac5eb4bf4bd17a11a9bdd9db62))


### Bug Fixes

* **impermanence:** asignar el dueño de cada servicio a su directorio persistido ([6abd77d](https://github.com/enerBydev/nixos-config/commit/6abd77d59f5323b8fccbf02baa2027d126a45b0d))
* **impermanence:** rechazar subrutas críticas y montajes en el wipe ([dba1074](https://github.com/enerBydev/nixos-config/commit/dba1074e5b8913a66e97aa6a2fcf0f5384fb95ad))
* **impermanence:** validar rutas del wipe y ampliar el test ([b3f22f8](https://github.com/enerBydev/nixos-config/commit/b3f22f83e93827020ae193d609f8430f241669de))
* **ssh:** exigir /persist montado y reparar permisos de host keys\n\nObservaciones del evaluador sobre 09c690f:\n\n- ssh-host-keys añade RequiresMountsFor=/persist: sin el montaje,\n  'install -d' crearía /persist/etc/ssh en el root efímero y sshd\n  usaría claves desechables en silencio. No se usa\n  ConditionPathIsMountPoint porque una condición solo salta la unidad\n  y en el VM test /persist es un directorio del root de test (no se\n  importa la config de hardware), así que sshd se quedaría sin claves.\n- Permisos: privadas 600, públicas 644 (antes .pub quedaba 600).\n- Loki: el VM test ahora simula /persist/var/lib/loki root:root y\n  comprueba la reparación real de systemd-tmpfiles (loki:loki 755),\n  igual que Grafana, en vez de un stat del estado de arranque.\n- VM test con 2 cores / 2048 MiB: el default (1 core) agotaba la\n  espera de 300 s del camino de alerta por saturación. ([e20f501](https://github.com/enerBydev/nixos-config/commit/e20f50121658a10e45e265398a52c0e88e57a23e))
* **ssh:** persistir solo las claves de host, no /etc/ssh ([09c690f](https://github.com/enerBydev/nixos-config/commit/09c690f0884f30a5f8fe7f6812dd8d2d59d8518b))


### Documentation

* **runbooks:** documentar alta de nodo permanente con tags ([45c5b25](https://github.com/enerBydev/nixos-config/commit/45c5b252bc5b68e1ca7037a9b3e34239176ac3ba))


### Tests

* **checks:** probar wipe stage-1 e impermanencia en nixosTest ([a6407ea](https://github.com/enerBydev/nixos-config/commit/a6407ea9faccb8ea59474e1db1f44e6e2e98af33))

## [0.2.0](https://github.com/enerBydev/nixos-config/compare/v0.1.0...v0.2.0) (2026-12-23)


### Features

* **atticd:** desplegar el servidor Attic en enerbyvm ([50fe22d](https://github.com/enerBydev/nixos-config/commit/50fe22de2f9fe46b79ca43c107b098074294ed89))
* **attic:** habilitar el cliente con la clave pública de la caché enerby ([b1681ec](https://github.com/enerBydev/nixos-config/commit/b1681ec9d4b82c073b8da412a7d95b58dfca3bc9))
* **ci:** verificar la política de pins de flake.lock ([3f08edc](https://github.com/enerBydev/nixos-config/commit/3f08edcab9ec4c9f8be0bcf0abc042221dcf37d1))
* **headscale:** añadir política ACL de mínimo privilegio ([543aad8](https://github.com/enerBydev/nixos-config/commit/543aad897d9ee0f1f582a6b843525e43020f7297))
* **headscale:** extender la malla a la LAN en enerbyvm (QA) ([425934e](https://github.com/enerBydev/nixos-config/commit/425934ec3fd174523611286868d56032be41e84c))
* **headscale:** habilitar malla zero-trust en enerbyvm ([f0c1231](https://github.com/enerBydev/nixos-config/commit/f0c12315d63c0207513313af130fd7a1479cd94a))
* **headscale:** servir TLS autofirmado en enerbyvm (QA) ([9b53abf](https://github.com/enerBydev/nixos-config/commit/9b53abf9f7c57e0e528e673c7443d43bda8baea8))
* **kernel:** añadir módulo kernel y runbook de una sola instancia ([055937e](https://github.com/enerBydev/nixos-config/commit/055937e410b61b409697165b101e5d9964b6aec5))
* **monitoring:** añadir SLO de disponibilidad y burn rate de sondas ([eb7a29e](https://github.com/enerBydev/nixos-config/commit/eb7a29ed8315e7ae1131b97f33ba2a9730d1fa46))
* **monitoring:** exigir token en ntfy y acotar su retención ([76ec3e9](https://github.com/enerBydev/nixos-config/commit/76ec3e9b5d1a0ae7580497f11cedc7027c089748))
* **monitoring:** sondear endpoints HTTP con blackbox exporter ([582d9ea](https://github.com/enerBydev/nixos-config/commit/582d9ea6de6e93272320b1417fcc3d500548fd95))


### Bug Fixes

* **headscale:** confiar en la CA local desde tailscaled (QA) ([3fbdce9](https://github.com/enerBydev/nixos-config/commit/3fbdce9240ad156d08167c3665616ae522308624))
* **headscale:** corregir tests de política y runbook de recarga ([b46f73f](https://github.com/enerBydev/nixos-config/commit/b46f73f63158b8fbad345be3c572a6cc84fb8781))
* **impermanence:** no persistir /etc/machine-id ([3cb20a1](https://github.com/enerBydev/nixos-config/commit/3cb20a14e83f1171c9f349caad2584b0e3295275))
* **monitoring:** comprobar auth anónima de ntfy sobre el topic existente ([57fb796](https://github.com/enerBydev/nixos-config/commit/57fb7964c7ed48d9a3f2c0fbd15afa3be7fc5038))
* **monitoring:** endurecer el hash efímero del test de ntfy ([0e961f2](https://github.com/enerBydev/nixos-config/commit/0e961f20a46e884683869d3078ca0a066296f631))
* **monitoring:** exigir suficiencia de datos en el burn rate del SLO ([b886817](https://github.com/enerBydev/nixos-config/commit/b8868173000599e03006fa2b4e36d2e67299d242))
* **monitoring:** separar módulos blackbox y acotar su alerta ([6f355b4](https://github.com/enerBydev/nixos-config/commit/6f355b43db66adfeca137a36eb0f6d5e89b5da6f))
* **system:** acotar generaciones de GRUB, journal y trusted-users ([872d117](https://github.com/enerBydev/nixos-config/commit/872d1177e65e4aa72bf13f508a6eed5d9fb4fe11))


### Documentation

* **dr:** consolidar disaster recovery y auditar la documentación ([ba6b7cc](https://github.com/enerBydev/nixos-config/commit/ba6b7cc9afbfead3d4e49dc0a60eacfcc71539c7)), closes [#26](https://github.com/enerBydev/nixos-config/issues/26)
* **runbooks:** aclarar rollback más allá de las 10 entradas de GRUB y retención de journald ([55dfbce](https://github.com/enerBydev/nixos-config/commit/55dfbce91918a291e4d847a32b791d26d47794e0))


### Tests

* **monitoring:** probar alerta -&gt; Alertmanager -&gt; ntfy en la VM ([22ffe94](https://github.com/enerBydev/nixos-config/commit/22ffe940d791b1277a362a154b9982b2fc3a1931))
* **monitoring:** validar el warm-up del SLO con promtool ([77f2539](https://github.com/enerBydev/nixos-config/commit/77f25398577ea0dea10013ac692c9f1c12328292))

## 0.1.0 (2026-12-22)


### Features

* **backup:** add restic module with verified restore test and impermanence module\n\n- modules/system/backup: my.backup.restic.{enable,repository,passwordFile,paths}\n  wrapping services.restic.backups.daily (initialize, prune 7 daily/4 weekly,\n  daily persistent timer).\n- modules/system/impermanence: my.impermanence.enable (default false) importing\n  the impermanence NixOS module and declaring environment.persistence."/persist";\n  disabled on enerbyvm because the VM has no /persist subvolume.\n- enerbyvm: QA restic repo /var/backup/restic-qa with a fixed QA password\n  created by tmpfiles and /var/lib/backup-test/known.txt in paths.\n- vm-enerbyvm: wait for restic-backups-daily.timer, run the backup, restore to\n  /tmp/restore and compare the sha256 of the test file.\n- docs: backup runbook with repository, password, retention, restore and status. ([97afc25](https://github.com/enerBydev/nixos-config/commit/97afc25b29e04302ca68b72645661b5cf7aeb8b9))
* **backup:** copy Grafana snapshot with restic and order after grafana-backup ([8391cbd](https://github.com/enerBydev/nixos-config/commit/8391cbd3cb403fbe8905917a97bc14fad7b4f10b))
* **checks:** add per-host toplevel build checks ([79d59e4](https://github.com/enerBydev/nixos-config/commit/79d59e43b5deaf12542577d90f0b4a7929085a06))
* **ci:** add SBOM and vulnix supply-chain job ([053129b](https://github.com/enerBydev/nixos-config/commit/053129b177ad79285f2a3fe96c02f910b6f4186c))
* **home:** move Home Manager config into modules/home as homeModules output ([279d90b](https://github.com/enerBydev/nixos-config/commit/279d90b01e381e9f3faf07a5b7e3e5cfdb1415de))
* **monitoring:** add infrastructure alerts for node exporter, alloy and prometheus ([ab6cb06](https://github.com/enerBydev/nixos-config/commit/ab6cb06c5a41bdfb2c41bc8156d28701569554d8))
* **monitoring:** add Prometheus, Grafana, Loki and Alloy stack ([f8b01cc](https://github.com/enerBydev/nixos-config/commit/f8b01cccebff836df3ee96c3663538ed793533d2))
* **monitoring:** provision Grafana datasources/dashboards and add alerting ([83d8435](https://github.com/enerBydev/nixos-config/commit/83d8435b6e5d7f5caad649a9f343c99029a220af))
* **sops:** integrate sops-nix with host age key ([1eb5f64](https://github.com/enerBydev/nixos-config/commit/1eb5f640e96bf9afa41ef68512f83af528fc09df))
* **user:** derive enerby password from sops secret ([1404509](https://github.com/enerBydev/nixos-config/commit/140450935d2e9a9bba965160524921d1d2a3db59))


### Bug Fixes

* **monitoring:** back up Grafana 13 database from data/grafana.db ([5d6036f](https://github.com/enerBydev/nixos-config/commit/5d6036f6dd31c74d7d6fbbac7f5708dcf2c5308d))
* **monitoring:** refine alert semantics and deduplicate notifications ([7bebb72](https://github.com/enerBydev/nixos-config/commit/7bebb721f4407425a40aee7659179a46bf16e34c))


### Documentation

* add Synaptic Dendritic Nix documentation system ([1918f4a](https://github.com/enerBydev/nixos-config/commit/1918f4aedead5c9d252bfc0fb7cc4c0f9878c24a))
* **locale:** document COSMIC keymap source for OQ-023\n\ncosmic-comp does not read XKB_DEFAULT_*: the Wayland keymap comes from\ncosmic-config (com.system76.CosmicComp/v1/xkb_config, RON). The\ncosmic-settings-daemon imports the systemd-localed X11 keymap, seeded by\nservices.xserver.xkb in /etc/X11/xorg.conf.d/00-keyboard.conf, when no\nCOSMIC xkb_config exists yet.\n\nKeep services.xserver.xkb (latam/nodeadkeys) and console.keyMap\n(la-latin1); the COSMIC session stays per-user in Settings. ([b2d443d](https://github.com/enerBydev/nixos-config/commit/b2d443d48ac06e69802da6ebac59ce8f69cc2fe4))
* **public:** rewrite README and add public guides ([c5e9737](https://github.com/enerBydev/nixos-config/commit/c5e973766299b80d3bb78d0726d4d39c94e30b4f))
* **runbooks:** add deploy, rollback, DR, secrets and install guides ([08152ff](https://github.com/enerBydev/nixos-config/commit/08152ff786e55dda29a5a6fb9ce8682e2090be97))
* **runbooks:** document real secret rotation and key custody ([6e99201](https://github.com/enerBydev/nixos-config/commit/6e992017463a83cc4ff19f99ca967b2406b0f58c))
* **workflow:** document dynamic decision pipeline ([01e861d](https://github.com/enerBydev/nixos-config/commit/01e861db77ca0bc6e6e895ea233ff71e216afa8c))


### Refactoring

* **features:** migrate enerbyvm host config to feature modules ([126e991](https://github.com/enerBydev/nixos-config/commit/126e991a0532a57a2925eaa677a7110a1707bb13))
* **features:** move COSMIC desktop config to a feature module ([3b6dd52](https://github.com/enerBydev/nixos-config/commit/3b6dd52799d0358ddd86d7d61cc8ffc0c63ee45f))
* **modules:** single source for shell integrations and program ownership\n\n- Remove fzf and zoxide from environment.systemPackages: Home Manager\n  already provides both in the user profile.\n- Drop the NixOS bash zoxide init (modules/features/bash): bash is not the\n  login shell and HM owns interactive shell integration.\n- Keep NixOS programs.zsh.enable for the login shell while HM generates\n  ~/.zshrc; documented in SPEC-07 ownership rule.\n- Disable fzf's Ctrl-R history widget so Atuin owns the binding (removes\n  the Home Manager evaluation warning).\n- Add SPEC-07 rule: NixOS owns account/login shell/services/boot/hardware;\n  HM owns dotfiles, interactive integrations and user packages. ([8fc4b06](https://github.com/enerBydev/nixos-config/commit/8fc4b06b5b105546b8c6fad31ce9431268002cb6))
* **vm-tests:** cover full enerbyvm host config ([ff63bf8](https://github.com/enerBydev/nixos-config/commit/ff63bf80fe9441de315c2f4f1b92b006c45aa604))


### Tests

* **checks:** add enerbyvm boot and login VM test ([d6579ca](https://github.com/enerBydev/nixos-config/commit/d6579ca8fbd46c675c98128b7109a98e6975ea28))
* **monitoring:** assert stack units and Grafana backup in VM test ([63b6ad4](https://github.com/enerBydev/nixos-config/commit/63b6ad4a30f93a5e535557624b570ea0e3eee395))


### CI

* add flake check and build matrix workflow ([083cfcf](https://github.com/enerBydev/nixos-config/commit/083cfcf0b128783f822f9fd4cd1512baee4e781d))
* **flake-check:** liberar disco en el runner antes del build de enerbyvm ([b57a49b](https://github.com/enerBydev/nixos-config/commit/b57a49b2bc3e114d42cd6e0ebe868d16e0502ba4))


### Miscellaneous

* release 0.1.0 ([16313c0](https://github.com/enerBydev/nixos-config/commit/16313c0e00a4ce342e641330f828625a6c1aa1d8))
