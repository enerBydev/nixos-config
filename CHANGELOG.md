# Changelog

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
