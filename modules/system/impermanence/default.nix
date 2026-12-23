{ inputs, ... }: {
  flake.nixosModules.impermanence = { config, lib, pkgs, ... }:
    let
      cfg = config.my.impermanence;

      # Rutas que nunca se borran: la raíz, el estado persistente, el store,
      # la configuración generada, los montajes virtuales y el estado base
      # del sistema.
      protectedExactly = [
        "/"
        "/home"
        "/root"
        "/tmp"
        "/var"
        "/var/lib"
        "/var/log"
      ];
      protectedWithChildren = [
        "/persist"
        "/nix"
        "/etc"
        "/boot"
        "/dev"
        "/proc"
        "/sys"
        "/run"
        "/usr"
        "/bin"
        "/sbin"
        "/lib"
        "/lib64"
        "/sysroot"
      ];

      segments = path: lib.splitString "/" path;
      isCanonicalAbsolute = path:
        lib.hasPrefix "/" path
        && !(lib.elem "" (lib.tail (segments path)))
        && !(lib.elem "." (segments path))
        && !(lib.elem ".." (segments path));

      isSafeWipePath = path:
        isCanonicalAbsolute path
        && !(lib.elem path protectedExactly)
        && !(lib.any (p: path == p || lib.hasPrefix (p + "/") path) protectedWithChildren);
    in {
      imports = [ inputs.impermanence.nixosModules.impermanence ];

      options.my.impermanence = {
        enable = lib.mkEnableOption "impermanencia del root con /persist";

        wipe = {
          enable = lib.mkEnableOption "wipe dirigido de rutas del root efímero en stage-1";

          paths = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            example = [ "/var/lib/ephemeral" ];
            description = ''
              Rutas absolutas y canónicas del root efímero que se borran en
              stage-1 antes de `initrd.target`. Se ejecutan como
              `rm -rf /sysroot<ruta>`, así que no pueden apuntar a rutas
              críticas como /, /persist, /nix, /home o /etc.
            '';
          };
        };
      };

      config = lib.mkMerge [
        {
          assertions = [
            {
              assertion = !cfg.wipe.enable || cfg.enable;
              message = "my.impermanence.wipe.enable requiere my.impermanence.enable = true.";
            }
            {
              assertion = lib.all isSafeWipePath cfg.wipe.paths;
              message = ''
                my.impermanence.wipe.paths debe contener rutas absolutas y
                canónicas fuera de las rutas críticas (/, /persist, /nix,
                /home, /etc, /boot, /dev, /proc, /sys, /run, /usr, /bin,
                /sbin, /lib, /lib64, /sysroot, /var, /var/lib, /var/log,
                /root, /tmp).
              '';
            }
          ];
        }

        (lib.mkIf cfg.enable {
          # Requiere un subvolumen (o partición) montado en /persist. Este
          # módulo aporta los bind mounts del estado declarado y, si se
          # activa, un wipe dirigido del root: no hay rollback btrfs. /home y
          # /nix viven en subvolúmenes propios y no se declaran completos aquí.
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

          # Wipe dirigido del root efímero, no un rollback btrfs: borra solo
          # las rutas declaradas y deja intacto el resto del disco. Corre en
          # stage-1 (initrd systemd), con el root montado en /sysroot y antes
          # de cambiar a stage-2, de modo que el root arranca limpio y
          # /persist (excluido por la aserción) conserva el estado declarado.
          boot.initrd.systemd.extraBin.rm =
            lib.mkIf cfg.wipe.enable "${pkgs.coreutils}/bin/rm";

          boot.initrd.systemd.services.impermanence-wipe = lib.mkIf cfg.wipe.enable {
            description = "Wipe targeted ephemeral paths from the root filesystem";
            wantedBy = [ "initrd.target" ];
            before = [ "initrd.target" ];
            after = [ "sysroot.mount" ];
            unitConfig.DefaultDependencies = false;
            serviceConfig.Type = "oneshot";
            script = ''
              set -eu
              ${lib.concatMapStringsSep "\n"
                (path: "rm -rf -- ${lib.escapeShellArg ("/sysroot" + path)}")
                cfg.wipe.paths}
            '';
          };
        })
      ];
    };
}
