{ self, ... }: {
  perSystem = { pkgs, lib, ... }: {
    checks.impermanence-ephemeral = pkgs.testers.nixosTest {
      name = "impermanence-ephemeral";

      nodes.machine = { lib, ... }: {
        imports = [ self.nixosModules.impermanence ];

        my.impermanence.enable = true;
        my.impermanence.wipe = {
          enable = true;
          # El orden importa: ephemeral-test se borra antes de que
          # wipe-link/foo aborte el script; after-link solo sobrevive si el
          # script se detuvo en la ruta rechazada.
          paths = [
            "/var/lib/ephemeral-test"
            "/var/lib/wipe-link/foo"
            "/var/lib/after-link"
          ];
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

        # Prueba de stage-1: una unidad del initrd que requiere el wipe deja
        # una marca en el disco con el boot_id. Si el wipe se moviera a
        # stage-2, esta unidad no podría ejecutarse en el initrd y la marca
        # no existiría.
        boot.initrd.systemd.services.wipe-stage1-proof = {
          requires = [ "impermanence-wipe.service" ];
          after = [ "impermanence-wipe.service" ];
          wantedBy = [ "initrd.target" ];
          before = [ "initrd.target" ];
          unitConfig.DefaultDependencies = false;
          serviceConfig.Type = "oneshot";
          # En el primer arranque el root del disco está vacío aún: se
          # escribe en la raíz de /sysroot, no en /var/lib.
          script = "cat /proc/sys/kernel/random/boot_id > /sysroot/wipe-stage1-proof";
        };

        # Sonda de stage-2: se ejecuta lo antes posible tras el switch-root y
        # escribe el boot_id del arranque actual. Si el wipe corriera en
        # stage-2 después de esta unidad, borraría la marca y el test
        # fallaría. La prueba de que el wipe corre en stage-1 la da
        # wipe-stage1-proof; esta sonda cubre además el orden dentro de
        # stage-2.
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

        # La marca la escribió el initrd después del wipe: el servicio corrió
        # en stage-1, no en stage-2.
        machine.succeed("grep -qx \"$(cat /proc/sys/kernel/random/boot_id)\" /wipe-stage1-proof")

        # Escape por symlink intermedio: en el siguiente stage-1
        # /var/lib/wipe-link/foo resuelve a /persist/foo. El servicio debe
        # rechazarlo sin borrar /persist.
        machine.succeed("ln -s /persist /var/lib/wipe-link")
        machine.succeed("mkdir -p /persist/foo")
        machine.succeed("touch /persist/foo/marker")

        # Centinela posterior a la ruta rechazada: si el script continuara
        # tras el error, se borraría. Su supervivencia prueba que abortó.
        machine.succeed("mkdir -p /var/lib/after-link")
        machine.succeed("touch /var/lib/after-link/marker")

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

        # El wipe corrió (borró ephemeral-test) pero se detuvo en el symlink:
        # ni el destino bajo /persist ni la ruta posterior se tocaron.
        machine.succeed("test -e /persist/foo/marker")
        machine.succeed("test -e /var/lib/after-link/marker")

        # stage-2 marcó este arranque después del wipe: si el wipe hubiera
        # corrido después de esa unidad, la marca no existiría o sería de un
        # arranque anterior.
        machine.succeed("grep -qx \"$(cat /proc/sys/kernel/random/boot_id)\" /var/lib/ephemeral-test/stage2-marker")
      '';
    };

    # Las aserciones de la opción se prueban sobre la configuración evaluada:
    # el orden de `assertions` es estable, así que una ruta rechazada añade un
    # índice fallido frente a una aceptada. Se prueba la aserción real, no una
    # copia de su lógica.
    checks.impermanence-wipe-assertions =
      let
        configFor = path: (pkgs.nixos {
          imports = [ self.nixosModules.impermanence ];
          # El módulo persiste directorios del usuario enerby; la aserción
          # necesita que el usuario exista al evaluar la configuración.
          users.users.enerby = { isNormalUser = true; home = "/home/enerby"; };
          system.stateVersion = "26.11";
          my.impermanence = {
            enable = true;
            wipe = {
              enable = true;
              paths = [ path ];
            };
          };
        }).config;

        failedIndexes = path:
          let
            assertions = (configFor path).assertions;
          in
          builtins.filter (index: !(builtins.elemAt assertions index).assertion)
            (builtins.genList (index: index) (builtins.length assertions));

        baseline = failedIndexes "/var/lib/wipe-baseline";
        accepted = path: failedIndexes path == baseline;

        failures = lib.runTests {
          testRejectsRoot = { expr = accepted "/"; expected = false; };
          testRejectsRelative = { expr = accepted "var/lib/ephemeral"; expected = false; };
          testRejectsParent = { expr = accepted "/var/../etc/passwd"; expected = false; };
          testRejectsTrailingParent = { expr = accepted "/var/lib/.."; expected = false; };
          testRejectsDoubleSlash = { expr = accepted "/var//lib/ephemeral"; expected = false; };
          testRejectsHome = { expr = accepted "/home"; expected = false; };
          testRejectsHomeSubpath = { expr = accepted "/home/enerby"; expected = false; };
          testRejectsRootSubpath = { expr = accepted "/root/.ssh"; expected = false; };
          testRejectsPersistSubpath = { expr = accepted "/persist/var/lib/foo"; expected = false; };
          testRejectsNixSubpath = { expr = accepted "/nix/store/foo"; expected = false; };
          testRejectsEtcSubpath = { expr = accepted "/etc/ssh"; expected = false; };
          testRejectsBootSubpath = { expr = accepted "/boot/loader"; expected = false; };
          testRejectsDevSubpath = { expr = accepted "/dev/sda"; expected = false; };
          testRejectsProcSubpath = { expr = accepted "/proc/1"; expected = false; };
          testRejectsSysSubpath = { expr = accepted "/sys/class"; expected = false; };
          testRejectsRunSubpath = { expr = accepted "/run/secrets"; expected = false; };
          testAcceptsEphemeral = { expr = accepted "/var/lib/ephemeral"; expected = true; };
        };
      in
      if failures == [ ] then
        pkgs.runCommand "impermanence-wipe-assertions" { } "touch $out"
      else
        lib.throwTestFailures { inherit failures; };
  };
}
