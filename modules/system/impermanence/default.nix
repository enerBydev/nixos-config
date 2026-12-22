{ inputs, ... }: {
  flake.nixosModules.impermanence = { config, lib, ... }: {
    imports = [ inputs.impermanence.nixosModules.impermanence ];

    options.my.impermanence.enable =
      lib.mkEnableOption "impermanencia del root con /persist";

    config = lib.mkIf config.my.impermanence.enable {
      # Requiere un subvolumen (o partición) montado en /persist. Este módulo
      # solo aporta los bind mounts del estado declarado: aún no hay wipe ni
      # rollback del root (pendiente, ver runbook de backup). /home y /nix
      # viven en subvolúmenes propios y no se declaran completos aquí.
      environment.persistence."/persist" = {
        hideMounts = true;

        directories = [
          "/var/log"
          "/var/lib/nixos"
          "/var/lib/systemd/coredump"
          # Contraseña del repositorio restic y su estado.
          "/var/lib/restic"
          # Repositorio local de QA y snapshots de Grafana.
          "/var/backup"
          # Claves de host de SSH.
          "/etc/ssh"
          # Clave age del host usada por sops-nix.
          "/var/lib/sops-nix"
          # Token de la caché Attic (cliente).
          "/var/lib/attic"
          # Estado de los servicios desplegados en enerbyvm. ntfy, Alertmanager,
          # Alloy y atticd usan DynamicUser: systemd expone /var/lib/<nombre>
          # como symlink a /var/lib/private/<nombre>, así que se persiste la
          # ruta real (verificado con systemctl show -p StateDirectory).
          "/var/lib/private/ntfy-sh"
          "/var/lib/private/alertmanager"
          "/var/lib/private/alloy"
          "/var/lib/private/atticd"
          # Prometheus no es DynamicUser: su stateDir por defecto en nixpkgs
          # es "prometheus2" (/var/lib/prometheus2).
          "/var/lib/prometheus2"
          "/var/lib/grafana"
          "/var/lib/loki"
        ];

        # machine-id no se persiste: systemd la genera en cada arranque y el
        # bind mount de archivo falla cuando /etc/machine-id ya existe ("A file
        # already exists at /etc/machine-id!"). networking.hostId no la fija:
        # escribe /etc/hostid, el host ID de ZFS (verificado en nixpkgs). Para
        # una identidad estable, usar environment.etc.machine-id y probarla en
        # la VM, nunca un bind mount de impermanence.
        files = [ ];

        users.enerby = {
          directories = [
            "Documents"
            "Downloads"
            "Pictures"
            "Videos"
            "Music"
            ".ssh"
            ".config/sops"
            ".local/share"
          ];
        };
      };
    };
  };
}
