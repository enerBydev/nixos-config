_: {
  flake.nixosModules.network =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.my.networking.hostName = lib.mkOption {
        type = lib.types.str;
        default = "nixos";
        example = "enerbyvm";
        description = ''
          Nombre del host. El perfil no impone uno: cada host lo fija.
        '';
      };

      options.my.networking.lanAddress = lib.mkOption {
        type = lib.types.str;
        default =
          let
            env = builtins.getEnv "SDN_LAN_ADDRESS";
          in
          if env != "" then env else "192.0.2.10";
        example = "192.168.122.211";
        description = ''
          IPv4 de la LAN del host. El default es el placeholder de ejemplo
          RFC 5737 192.0.2.10: en evaluación pura (nix flake check) no hay
          entorno y builtins.getEnv devuelve "". Para desplegar en el host
          real sin editar archivos: exporta SDN_LAN_ADDRESS=<ip real> y usa
          nixos-rebuild --impure (también lo consumen el server_url de
          Headscale y el targetHost de Colmena en enerbyvm).
        '';
      };

      config = {
        warnings =
          lib.optional (config.my.networking.lanAddress == "192.0.2.10")
            "my.networking.lanAddress usa la IP de ejemplo 192.0.2.10; exporta SDN_LAN_ADDRESS y usa nixos-rebuild --impure para desplegar en el host real.";

        networking.hostName = config.my.networking.hostName;
        networking.networkmanager.enable = true;

        services.openssh = {
          enable = true;
          # Claves de host estables en /persist (el root es efímero). La
          # generación la hace ssh-host-keys, no la unidad de nixpkgs: esa
          # crearía el directorio 0755 y competiría por los mismos ficheros.
          generateHostKeys = false;
          hostKeys = [
            {
              type = "ed25519";
              path = "/persist/etc/ssh/ssh_host_ed25519_key";
            }
            {
              type = "rsa";
              bits = 4096;
              path = "/persist/etc/ssh/ssh_host_rsa_key";
            }
          ];
          settings = {
            PasswordAuthentication = false;
            KbdInteractiveAuthentication = false;
            PermitRootLogin = "no";
            MaxAuthTries = 3;
          };
        };

        # /persist/etc/ssh es el ÚNICO estado de SSH que sobrevive al wipe:
        # /etc/ssh no se persiste porque NixOS genera ahí sshd_config en cada
        # activación y un bind mount lo ocultaría. Esta unidad crea el
        # directorio con permisos estrictos, genera las claves si faltan y
        # repara modo/dueño en cada arranque antes de que arranque sshd.
        systemd.services.ssh-host-keys = {
          description = "Create and repair persistent SSH host keys";
          wantedBy = [ "sshd.service" ];
          before = [ "sshd.service" ];
          # /persist es el ÚNICO estado de SSH que sobrevive. Sin esta
          # dependencia, si /persist no llegara a montarse, 'install -d'
          # crearía /persist/etc/ssh en el root efímero y sshd arrancaría en
          # silencio con claves desechables. RequiresMountsFor añade Requires=
          # y After= sobre el .mount que contiene la ruta: si /persist falla,
          # esta unidad falla antes del script y sshd falla de forma visible.
          # No se añade ConditionPathIsMountPoint=/persist: una condición solo
          # SALTA la unidad (no falla), y en el VM test /persist es un
          # directorio del root del disco de test (no se importa la config de
          # hardware), así que saltaría y sshd arrancaría sin claves.
          unitConfig.RequiresMountsFor = [ "/persist" ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          script = ''
            set -eu
            umask 077

            install -d -m 0700 -o root -g root /persist/etc/ssh

            if [ ! -s /persist/etc/ssh/ssh_host_ed25519_key ]; then
              ${pkgs.openssh}/bin/ssh-keygen -t ed25519 -N "" -f /persist/etc/ssh/ssh_host_ed25519_key
            fi
            if [ ! -s /persist/etc/ssh/ssh_host_rsa_key ]; then
              ${pkgs.openssh}/bin/ssh-keygen -t rsa -b 4096 -N "" -f /persist/etc/ssh/ssh_host_rsa_key
            fi

            # Privadas 600 (sshd las rechaza si otro usuario puede leerlas);
            # públicas 644 por convención. La .pub es derivable de la privada
            # y sshd no la usa: si falta, no se hace fallar la unidad (set -eu).
            for key in /persist/etc/ssh/ssh_host_ed25519_key /persist/etc/ssh/ssh_host_rsa_key; do
              chmod 600 "$key"
              chown root:root "$key"
              if [ -e "$key.pub" ]; then
                chmod 644 "$key.pub"
                chown root:root "$key.pub"
              fi
            done
          '';
        };
        networking.firewall.enable = true;
      };
    };
}
