{ inputs, ... }: {
  flake.nixosModules.impermanence = { config, lib, pkgs, ... }:
    let
      cfg = config.my.impermanence;

      # Rutas que nunca se borran. La distinción es deliberada y la repite
      # el mensaje de la aserción:
      #
      # - exactOnly: solo se rechaza la ruta exacta. /var y /var/lib deben
      #   poder contener datos efímeros legítimos, como
      #   /var/lib/ephemeral-test, que es justo lo que el wipe borra.
      # - withChildren: se rechaza la ruta y todo su árbol. /tmp, /var/log y
      #   /var/tmp guardan estado que el sistema espera conservar (/var/log
      #   además se persiste en /persist); el resto son rutas críticas.
      protectedExactly = [
        "/"
        "/var"
        "/var/lib"
      ];
      protectedWithChildren = [
        "/tmp"
        "/var/log"
        "/var/tmp"
        "/persist"
        "/nix"
        "/home"
        "/root"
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
                canónicas. Se rechazan exactamente /, /var y /var/lib (para
                que siga siendo válido un efímero como
                /var/lib/ephemeral-test) y cualquier subruta de /tmp,
                /var/log, /var/tmp, /persist, /nix, /home, /root, /etc,
                /boot, /dev, /proc, /sys, /run, /usr, /bin, /sbin, /lib,
                /lib64 y /sysroot.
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
          boot.initrd.systemd.extraBin = lib.mkIf cfg.wipe.enable {
            rm = "${pkgs.coreutils}/bin/rm";
            realpath = "${pkgs.coreutils}/bin/realpath";
            findmnt = "${pkgs.util-linux}/bin/findmnt";
          };

          boot.initrd.systemd.services.impermanence-wipe = lib.mkIf cfg.wipe.enable {
            description = "Wipe targeted ephemeral paths from the root filesystem";
            wantedBy = [ "initrd.target" ];
            before = [ "initrd.target" ];
            after = [ "sysroot.mount" ];
            unitConfig.DefaultDependencies = false;
            serviceConfig.Type = "oneshot";
            script = ''
              set -eu

              reject() {
                echo "impermanence-wipe: rechazado '$1': $2" >&2
                exit 1
              }

              wipe() {
                path=$1
                if ! target=$(realpath -m -- "/sysroot$path"); then
                  echo "impermanence-wipe: no se pudo resolver '$path'" >&2
                  exit 1
                fi

                case "$target" in
                  /sysroot/*) ;;
                  *) reject "$path" "resuelve fuera de /sysroot ('$target')" ;;
                esac

                if [ "$target" = /sysroot ]; then
                  reject "$path" "es la raíz del sistema ('$target')"
                fi

                # Solo exactas: /var y /var/lib pueden contener efímeros
                # legítimos (p. ej. /var/lib/ephemeral-test).
                for protected in ${lib.escapeShellArgs (map (p: "/sysroot" + p) (lib.remove "/" protectedExactly))}; do
                  if [ "$target" = "$protected" ]; then
                    reject "$path" "es la ruta protegida ''${protected#/sysroot} ('$target')"
                  fi
                done

                # Con todo el árbol: ningún descendiente es desechable.
                for protected in ${lib.escapeShellArgs (map (p: "/sysroot" + p) protectedWithChildren)}; do
                  case "$target" in
                    "$protected" | "$protected"/*)
                      reject "$path" "resuelve bajo la ruta protegida ''${protected#/sysroot} ('$target')"
                      ;;
                  esac
                done

                # Si la ruta o el ancestro existente más cercano cuelga de un
                # montaje distinto del root de /sysroot, el borrado
                # atravesaría un sistema de archivos ajeno (p. ej. /persist
                # bindeado en stage-2 o un tmpfs).
                probe=$target
                while [ "$probe" != /sysroot ] && [ ! -e "$probe" ]; do
                  probe=''${probe%/*}
                  [ -n "$probe" ] || probe=/
                done
                if ! containing=$(findmnt --noheadings --output TARGET --target "$probe"); then
                  echo "impermanence-wipe: no se pudo comprobar el montaje de '$probe'" >&2
                  exit 1
                fi
                case "$containing" in
                  /sysroot) ;;
                  *) reject "$path" "'$target' está bajo el montaje '$containing'" ;;
                esac

                # Riesgo residual TOCTOU: realpath, findmnt y rm son pasos
                # separados; un actor concurrente podría cambiar symlinks o
                # montajes entre ellos. En stage-1 no corre ningún proceso no
                # confiable y /persist todavía no está montado, así que se
                # acepta el riesgo: rm(1) no permite validar y borrar de forma
                # atómica.
                rm -rf -- "$target"
              }

              ${lib.concatMapStringsSep "\n" (path: "wipe ${lib.escapeShellArg path}") cfg.wipe.paths}
            '';
          };
        })
      ];
    };
}
