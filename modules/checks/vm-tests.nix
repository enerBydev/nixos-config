{ self, ... }: {
  perSystem = { pkgs, ... }: {
    checks.vm-enerbyvm = pkgs.testers.nixosTest {
      name = "enerbyvm-smoke";
      globalTimeout = 15 * 60;

      nodes.machine = { lib, ... }: {
        imports = [
          self.nixosModules.enerbyvmSystem
          self.nixosModules.homeManager
          self.nixosModules.core
          self.nixosModules.network
          self.nixosModules.sops
        ];

        # El test no dispone de la clave age del host.
        my.sops.enable = lib.mkForce false;

        # El marco de test aporta su propio pkgs y prohíbe definir nixpkgs.config.
        # Reutilizamos el pkgs del host (que ya lleva la política de unfree) y
        # vaciamos nixpkgs.config para satisfacer esa restricción.
        nixpkgs.pkgs = lib.mkForce self.nixosConfigurations.enerbyvm.pkgs;
        nixpkgs.config = lib.mkForce { };
      };

      testScript = ''
        machine.wait_for_unit("multi-user.target")
        machine.succeed("id enerby")
        machine.succeed("su - enerby -c 'zsh -c exit'")
        machine.succeed("systemctl is-system-running --wait")
      '';
    };
  };
}
