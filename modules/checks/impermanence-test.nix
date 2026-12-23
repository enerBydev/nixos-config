{ self, ... }: {
  perSystem = { pkgs, ... }: {
    checks.impermanence-ephemeral = pkgs.testers.nixosTest {
      name = "impermanence-ephemeral";

      nodes.machine = { lib, ... }: {
        imports = [ self.nixosModules.impermanence ];

        my.impermanence.enable = true;
        my.impermanence.wipe = {
          enable = true;
          paths = [ "/var/lib/ephemeral-test" ];
        };

        # Solo el estado que prueba el test: se descarta el listado real del
        # host (servicios, usuarios) para no arrastrarlo a un nodo mínimo.
        # /persist es aquí un directorio del root del disco de test, no un
        # subvolumen aparte: el test no prueba el montaje de /persist, solo
        # que el wipe no lo toca porque las rutas son dirigidas.
        environment.persistence."/persist" = lib.mkForce {
          hideMounts = true;
          directories = [ "/var/lib/persist-test" ];
        };

        # Sonda de stage-2: se ejecuta lo antes posible tras el switch-root y
        # escribe el boot_id del arranque actual. Si el wipe corriera en
        # stage-2 después de esta unidad, borraría la marca y el test
        # fallaría. No prueba que el wipe venga del initrd: un servicio de
        # stage-2 anterior a sysinit.target pasaría igual.
        systemd.services.stage2-marker = {
          wantedBy = [ "sysinit.target" ];
          before = [ "sysinit.target" ];
          unitConfig.DefaultDependencies = false;
          serviceConfig.Type = "oneshot";
          script = ''
            mkdir -p /var/lib/ephemeral-test
            cat /proc/sys/kernel/random/boot_id > /var/lib/ephemeral-test/stage2-marker
          '';
        };
      };

      testScript = ''
        machine.wait_for_unit("multi-user.target")

        # Primer arranque: una marca efímera y otra persistente. La
        # persistente se escribe a través del bind mount de impermanence,
        # así que acaba en /persist.
        # Control: esta marca no la toca el wipe y debe sobrevivir, para
        # descartar que el disco se haya reiniciado en vez de conservarse.
        machine.succeed("touch /var/lib/ephemeral-test/marker")
        machine.succeed("mkdir -p /var/lib/control-test")
        machine.succeed("touch /var/lib/control-test/marker")
        machine.succeed("touch /var/lib/persist-test/marker")
        machine.succeed("test -e /persist/var/lib/persist-test/marker")

        # Reinicio en frío: mismo disco, stage-1 se ejecuta otra vez.
        machine.shutdown()
        machine.start()
        machine.wait_for_unit("multi-user.target")

        # El wipe borró lo efímero; /persist sobrevivió al reinicio y
        # impermanence volvió a montarlo en /var/lib/persist-test.
        machine.succeed("test -e /var/lib/control-test/marker")
        machine.succeed("test ! -e /var/lib/ephemeral-test/marker")
        machine.succeed("test -e /var/lib/persist-test/marker")
        machine.succeed("mountpoint -q /var/lib/persist-test")

        # stage-2 marcó este arranque después del wipe: si el wipe hubiera
        # corrido después de esa unidad, la marca no existiría o sería de un
        # arranque anterior.
        machine.succeed("grep -qx \"$(cat /proc/sys/kernel/random/boot_id)\" /var/lib/ephemeral-test/stage2-marker")
      '';
    };
  };
}
