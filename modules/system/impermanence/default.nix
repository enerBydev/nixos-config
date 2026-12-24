{ inputs, ... }: {
  flake.nixosModules.impermanence =
    {
      config,
      lib,
      pkgs,
      options,
      ...
    }:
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
      isCanonicalAbsolute =
        path:
        lib.hasPrefix "/" path
        && !(lib.elem "" (lib.tail (segments path)))
        && !(lib.elem "." (segments path))
        && !(lib.elem ".." (segments path));

      isSafeWipePath =
        path:
        isCanonicalAbsolute path
        && !(lib.elem path protectedExactly)
        && !(lib.any (p: path == p || lib.hasPrefix (p + "/") path) protectedWithChildren);
    in
    {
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

            # /etc/ssh NO se persiste: NixOS genera ahí sshd_config y el
            # resto de la configuración en cada activación, y un bind mount
            # sobre /etc/ssh los oculta (sshd.service falla). Las claves de
            # host viven en /persist/etc/ssh y las gestiona ssh-host-keys
            # (modules/system/network).
            directories = [
              "/var/log"
              "/var/lib/nixos"
              "/var/lib/systemd/coredump"
              # Token de la caché Attic (cliente).
              "/var/lib/attic"
              # /root no persiste. El cliente ssh de root (por ejemplo la
              # clave que usa restic-backups-offsite.service para el
              # repositorio offsite en #30) necesita sobrevivir a los
              # reinicios. Sin claves privadas en el repo: el directorio solo
              # se persiste y la clave se provisiona fuera del repo.
              {
                directory = "/root/.ssh";
                user = "root";
                group = "root";
                mode = "0700";
              }
            ]
            # Estado de servicios con usuario estático. impermanence crea la
            # carpeta en /persist con el dueño y modo indicados y el bind
            # mount los hereda: sin esto nace root:root 0755 y el servicio no
            # puede escribir en su propio stateDir (Grafana falla en su
            # ExecStartPre al enlazar su configuración). Se condicionan al
            # servicio porque `directories` es una lista y no admite mkIf por
            # elemento; lib.optionals consigue lo mismo sobre el valor.
            ++ lib.optionals config.services.grafana.enable [
              {
                directory = "/var/lib/grafana";
                user = "grafana";
                group = "grafana";
                mode = "0755";
              }
            ]
            ++ lib.optionals config.services.loki.enable [
              {
                directory = "/var/lib/loki";
                user = "loki";
                group = "loki";
                mode = "0755";
              }
            ]
            ++ lib.optionals config.services.prometheus.enable [
              # Prometheus no es DynamicUser: su stateDir por defecto en
              # nixpkgs es "prometheus2" (/var/lib/prometheus2).
              {
                directory = "/var/lib/prometheus2";
                user = "prometheus";
                group = "prometheus";
                mode = "0755";
              }
            ]
            ++ lib.optionals config.services.headscale.enable [
              # El módulo de nixpkgs usa StateDirectoryMode = "0750".
              {
                directory = "/var/lib/headscale";
                user = "headscale";
                group = "headscale";
                mode = "0750";
              }
            ]
            ++ lib.optionals config.services.tailscale.enable [
              # tailscaled no fija User=: corre como root.
              {
                directory = "/var/lib/tailscale";
                user = "root";
                group = "root";
                mode = "0755";
              }
            ]
            ++ lib.optionals (config.services.restic.backups != { }) [
              # Contraseña del repositorio restic y su estado.
              {
                directory = "/var/lib/restic";
                user = "root";
                group = "root";
                mode = "0700";
              }
            ]
            ++ lib.optionals (config.services.grafana.enable || config.services.restic.backups != { }) [
              # Repositorio local de QA y snapshots de Grafana.
              {
                directory = "/var/backup";
                user = "root";
                group = "root";
                mode = "0700";
              }
            ]
            ++ lib.optionals (options ? sops && config.sops.age.keyFile != null) [
              # Clave age del host usada por sops-nix.
              {
                directory = "/var/lib/sops-nix";
                user = "root";
                group = "root";
                mode = "0700";
              }
            ]
            # Servicios con DynamicUser. systemd expone /var/lib/<nombre>
            # como symlink a /var/lib/private/<nombre> y gestiona el
            # ownership transitorio al arrancar el servicio; en reposo la
            # carpeta persistida es root:root 0700. Se persiste la ruta real
            # (verificado con systemctl show -p StateDirectory).
            ++ lib.optionals config.services.ntfy-sh.enable [
              {
                directory = "/var/lib/private/ntfy-sh";
                user = "root";
                group = "root";
                mode = "0700";
              }
            ]
            ++ lib.optionals config.services.prometheus.alertmanager.enable [
              {
                directory = "/var/lib/private/alertmanager";
                user = "root";
                group = "root";
                mode = "0700";
              }
            ]
            ++ lib.optionals config.services.alloy.enable [
              {
                directory = "/var/lib/private/alloy";
                user = "root";
                group = "root";
                mode = "0700";
              }
            ]
            ++ lib.optionals config.services.atticd.enable [
              {
                directory = "/var/lib/private/atticd";
                user = "root";
                group = "root";
                mode = "0700";
              }
            ];

            # machine-id no se persiste: systemd la genera en cada arranque y el
            # bind mount de archivo falla cuando /etc/machine-id ya existe ("A file
            # already exists at /etc/machine-id!"). networking.hostId no la fija:
            # escribe /etc/hostid, el host ID de ZFS (verificado en nixpkgs). Para
            # una identidad estable, usar environment.etc.machine-id y probarla en
            # la VM, nunca un bind mount de impermanence.
            files = [ ];

            users.enerby = {
              # Deben coincidir con xdg.userDirs de modules/home/users/enerby
              # (nombres en inglés, fuente única de verdad).
              directories = [
                "Desktop"
                "Documents"
                "Downloads"
                "Pictures"
                "Videos"
                "Music"
                "Templates"
                "Public"
                "Projects"
                ".ssh"
                ".config/sops"
                ".local/share"
              ];
            };
          };

          # environment.persistence solo fija dueño y modo al CREAR el
          # directorio. Si /persist/var/lib/<servicio> ya existía con otro
          # dueño (p. ej. root:root de una instalación anterior), el bind
          # mount hereda ese dueño y el servicio no puede escribir. Las
          # reglas de tmpfiles corren después de los montajes y reparan el
          # directorio en cada arranque.
          systemd.tmpfiles.rules =
            lib.optionals config.services.grafana.enable [
              "d /var/lib/grafana 0755 grafana grafana -"
            ]
            ++ lib.optionals config.services.loki.enable [
              "d /var/lib/loki 0755 loki loki -"
            ];
          # Prometheus no necesita regla: su unidad declara
          # StateDirectory=prometheus2 con StateDirectoryMode=0700 y systemd
          # repara dueño y modo antes de arrancarlo.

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
                for protected in ${
                  lib.escapeShellArgs (map (p: "/sysroot" + p) (lib.remove "/" protectedExactly))
                }; do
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
