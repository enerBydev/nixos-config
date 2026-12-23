{ self, ... }: {
  perSystem = { pkgs, ... }: {
    checks.impermanence-ephemeral = pkgs.testers.nixosTest {
      name = "impermanence-ephemeral";

      nodes.machine = { lib, ... }: {
        imports = [ self.nixosModules.impermanence ];

        my.impermanence.enable = true;

        # Solo el estado que prueba el wipe: se descarta el listado real del
        # host (servicios, usuarios) para no arrastrarlo a un nodo mínimo.
        environment.persistence."/persist" = lib.mkForce {
          hideMounts = true;
          directories = [ "/var/lib/persist-test" ];
        };

        # Wipe del root en stage-1. En nixpkgs 26.11 el initrd es systemd y
        # boot.initrd.postDeviceCommands ya no existe: el equivalente es un
        # servicio ordenado tras sysroot.mount (el root queda en /sysroot).
        # /persist representa el subvolumen/montaje excluido del wipe; aquí
        # es un directorio del disco de test, como permite el diseño.
        boot.initrd.systemd.extraBin.rm = "${pkgs.coreutils}/bin/rm";
        boot.initrd.systemd.services.impermanence-wipe = {
          description = "Wipe the ephemeral root (impermanence)";
          wantedBy = [ "initrd.target" ];
          after = [ "sysroot.mount" ];
          unitConfig.DefaultDependencies = false;
          serviceConfig.Type = "oneshot";
          script = "rm -rf /sysroot/var/lib/ephemeral-test";
        };
      };

      testScript = ''
        machine.wait_for_unit("multi-user.target")

        # Primer arranque: una marca efímera y otra persistente. La
        # persistente se escribe a través del bind mount de impermanence,
        # así que acaba en /persist.
        # Control: esta marca no la toca el wipe y debe sobrevivir, para
        # descartar que el disco se haya reiniciado en vez de conservarse.
        machine.succeed("mkdir -p /var/lib/ephemeral-test /var/lib/control-test")
        machine.succeed("touch /var/lib/ephemeral-test/marker")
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
      '';
    };
  };
}
