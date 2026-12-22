{ inputs, ... }: {
  flake.nixosModules.impermanence = { config, lib, ... }: {
    imports = [ inputs.impermanence.nixosModules.impermanence ];

    options.my.impermanence.enable =
      lib.mkEnableOption "impermanencia del root con /persist";

    config = lib.mkIf config.my.impermanence.enable {
      # Requiere un subvolumen (o partición) montado en /persist: todo lo que
      # no se declare aquí se pierde en cada arranque. No se activa en
      # enerbyvm porque la VM no tiene /persist; ver docs/public/runbooks/backup.md.
      environment.persistence."/persist" = {
        hideMounts = true;

        directories = [
          "/var/log"
          "/var/lib/nixos"
          "/var/lib/systemd/coredump"
          # Contraseña del repositorio restic y su estado.
          "/var/lib/restic"
          # Claves de host de SSH.
          "/etc/ssh"
        ];

        files = [
          "/etc/machine-id"
        ];

        users.enerby = {
          directories = [
            "Documents"
            "Downloads"
            "Pictures"
            "Videos"
            "Music"
            ".ssh"
            ".local/share"
          ];
          files = [
            ".config/sops/age/keys.txt"
          ];
        };
      };
    };
  };
}
