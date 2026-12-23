{ ... }: {
  flake.nixosModules.network = { config, lib, pkgs, ... }: {
    options.my.networking.hostName = lib.mkOption {
      type = lib.types.str;
      default = "nixos";
      example = "enerbyvm";
      description = ''
        Nombre del host. El perfil no impone uno: cada host lo fija.
      '';
    };

    config = {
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

          for key in /persist/etc/ssh/ssh_host_ed25519_key /persist/etc/ssh/ssh_host_rsa_key; do
            chmod 600 "$key"
            chown root:root "$key"
          done
        '';
      };
      networking.firewall.enable = true;
    };
  };
}
