_: {
  flake.nixosModules.builders = { config, lib, ... }: {
    options.my.builders = {
      enable = lib.mkEnableOption "builders remotos (builds distribuidos)";

      machines = lib.mkOption {
        type = lib.types.listOf (
          lib.types.submodule {
            options = {
              hostName = lib.mkOption {
                type = lib.types.str;
                example = "builder.example.org";
                description = ''
                  Nombre o IP del host que ejecuta el daemon de Nix.
                '';
              };

              system = lib.mkOption {
                type = lib.types.str;
                example = "x86_64-linux";
                description = ''
                  Sistema que puede construir el builder. Debe coincidir con el
                  de los derivations que se le despachan.
                '';
              };

              maxJobs = lib.mkOption {
                type = lib.types.int;
                default = 1;
                description = ''
                  Builds concurrentes que admite el builder. Es una pista para el
                  planificador local: el daemon remoto impone además sus límites.
                '';
              };

              speedFactor = lib.mkOption {
                type = lib.types.numbers.nonnegative;
                default = 1;
                example = 2;
                description = ''
                  Velocidad relativa del builder frente a los demás (mayor es más
                  rápido). Se usa para repartir trabajo, no para medir nada.
                '';
              };

              sshUser = lib.mkOption {
                type = lib.types.str;
                default = "root";
                example = "builder";
                description = ''
                  Usuario SSH en el builder. Su daemon debe tenerlo en
                  nix.settings.trusted-users o rechazará los builds.
                '';
              };

              sshKey = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                example = "/var/lib/nix-builder/id_ed25519";
                description = ''
                  Ruta LOCAL a la clave privada SSH, sin passphrase. Debe estar
                  fuera del store de Nix: el daemon la lee en runtime y nunca
                  debe acabar en una generación. null = usar la configuración
                  SSH de root (que es el usuario del daemon).
                '';
              };

              protocol = lib.mkOption {
                type = lib.types.enum [
                  "ssh"
                  "ssh-ng"
                ];
                default = "ssh-ng";
                description = ''
                  Protocolo de transporte al builder. ssh-ng es el protocolo
                  nativo de Nix sobre SSH (requiere Nix reciente en ambos lados);
                  ssh usa el comando ssh y el protocolo legacy.
                '';
              };
            };
          }
        );
        default = [ ];
        description = ''
          Builders remotos. Cada máquina debe compartir la MISMA instancia de
          nixpkgs que el host que despacha (ADR-0004): con otra instancia los
          derivations no coinciden y el build se rehace en vez de aprovechar la
          caché. El builder también necesita ver una caché con las closures
          (o las recibe por SSH) y confiar en el usuario SSH en su daemon.
        '';
      };
    };

    config = lib.mkIf config.my.builders.enable {
      nix.distributedBuilds = true;

      nix.buildMachines = map (machine: {
        inherit (machine)
          hostName
          system
          maxJobs
          speedFactor
          sshUser
          sshKey
          protocol
          ;
      }) config.my.builders.machines;

      # El daemon remoto resuelve los inputs desde SUS substituters en vez de
      # recibirlos todos por SSH. Si no ve la misma caché, Nix los copia igual.
      nix.settings.builders-use-substitutes = true;

      assertions = map (machine: {
        assertion = machine.sshKey == null || !(lib.hasPrefix "/nix/store/" machine.sshKey);
        message = "my.builders.machines.${machine.hostName}.sshKey debe apuntar fuera del store de Nix";
      }) config.my.builders.machines;
    };
  };
}
