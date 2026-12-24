{ self, inputs, ... }:
let
  # IP de la LAN del host. En evaluación pura (nix flake check) no hay
  # entorno y builtins.getEnv devuelve "", así que se usa el placeholder
  # 192.0.2.10; para el host real: SDN_LAN_ADDRESS=<ip> y --impure.
  lanAddress =
    let
      env = builtins.getEnv "SDN_LAN_ADDRESS";
    in
    if env != "" then env else "192.0.2.10";

  # Claves known_hosts del destino offsite: una o varias líneas
  # "<host> <tipo> <base64>" (p. ej. la salida de ssh-keyscan). Se ignoran
  # líneas vacías y comentarios (# ...). En evaluación pura builtins.getEnv
  # devuelve "": lista vacía y no se declara ninguna clave. Nunca se guardan
  # IPs ni claves reales en el repo.
  offsiteSshKnownHosts =
    let
      parseLine =
        line:
        let
          fields = builtins.filter (s: s != "") (
            builtins.filter builtins.isString (builtins.split "[[:space:]]+" line)
          );
        in
        if builtins.length fields >= 3 && builtins.substring 0 1 (builtins.elemAt fields 0) != "#" then
          {
            hostNames = [ (builtins.elemAt fields 0) ];
            publicKey = "${builtins.elemAt fields 1} ${builtins.elemAt fields 2}";
          }
        else
          null;
    in
    builtins.filter (entry: entry != null) (
      map parseLine (
        builtins.filter builtins.isString (
          builtins.split "\n" (builtins.getEnv "SDN_OFFSITE_SSH_KNOWN_HOSTS")
        )
      )
    );

  # Scrub de btrfs atado al hardware real: el VM test importa
  # self.nixosModules.enerbyvm (sin _hardware-configuration.nix ni este
  # módulo), así que no activa el scrub sobre su root no-btrfs; el módulo de
  # NixOS exige al menos un btrfs montado en fileSystems si se habilita.
  btrfsScrub = { config, lib, ... }: {
    services.btrfs.autoScrub.enable = lib.mkIf (lib.any (fs: fs.fsType == "btrfs") (
      lib.attrValues config.fileSystems
    )) true;
  };

  # Configuración NixOS completa de la VM, compartida entre la definición
  # del flake (nixosConfigurations) y el hive de Colmena.
  enerbyvmModules = [
    ./_hardware-configuration.nix
    self.nixosModules.enerbyvm
    btrfsScrub
  ];
in
{
  # Agregador con toda la configuración del host. Lo consumen tanto la
  # definición real del host como los VM tests (más la config de hardware).
  flake.nixosModules.enerbyvm = { lib, pkgs, ... }: {
    imports = with self.nixosModules; [
      enerbyvmSystem
      homeManager
      core
      kernel
      builders
      network
      cache
      atticd
      headscale
      proxy
      containers
      sops
      cosmic
      printing
      audio
      fonts
      firefox
      packages
      wrapper-zsh
      wrapper-foot
      monitoring
      monitoring-backup
      backup
      impermanence
    ];

    # Identidad y disco de arranque de esta VM: el perfil server no los fija.
    my.networking.hostName = "enerbyvm";
    my.networking.lanAddress = lanAddress;
    my.boot.grubDevice = "/dev/vda";

    # QA del slice de observabilidad (#27): el stack corre aquí solo para
    # probarlo en la VM. El servidor real (enerbyservice) aún no existe.
    my.monitoring.enable = true;

    # QA: la sonda HTTPS de Headscale no puede validar su certificado (CA
    # local autofirmada, #29c). Nunca activar esto fuera de la VM.
    my.monitoring.blackbox.insecureSkipVerify = true;

    # Backup restic de QA (#30): repositorio local y contraseña fija de QA
    # creada por tmpfiles. Nunca usar esta contraseña fuera de la VM.
    my.backup.restic = {
      enable = true;
      repository = "/var/backup/restic-qa";
      passwordFile = "/var/lib/restic/qa-password";
      # El snapshot de Grafana viaja en la misma copia restic que los datos
      # de prueba: el backup local de Grafana ya no queda solo en el disco.
      paths = [
        "/var/lib/backup-test"
        "/var/backup/grafana"
      ];
    };

    # Offsite de QA (#30): segundo job restic con las mismas paths. El
    # repository no se fija aquí: el módulo lo toma de SDN_OFFSITE_REPOSITORY
    # o del placeholder público (con warning) en evaluación pura; el test de
    # VM lo sobrescribe a una ruta local.
    my.backup.restic.offsite = {
      enable = true;
      passwordFile = "/var/lib/restic/offsite-password";
      sshKnownHosts = offsiteSshKnownHosts;
    };

    # Orden entre unidades reales (verificado con nix eval):
    # restic-backups-daily.service copia /var/backup/grafana, así que debe
    # ejecutarse después de grafana-backup.service. `wants` arranca el backup
    # de Grafana si aún no corrió; `after` espera a que termine.
    systemd.services.restic-backups-daily = {
      wants = [
        "grafana-backup.service"
        "restic-qa-password.service"
      ];
      after = [ "grafana-backup.service" ];
    };

    # El job offsite copia las mismas rutas: mismo orden y misma contraseña
    # de QA que el job local.
    systemd.services.restic-backups-offsite = {
      wants = [
        "grafana-backup.service"
        "restic-offsite-password.service"
      ];
      after = [ "grafana-backup.service" ];
    };

    # Impermanence activo: la VM ya tiene /persist (subvolumen btrfs) con el
    # estado presembrado; solo sobrevive lo declarado en el módulo.
    my.impermanence.enable = true;

    # Wipe dirigido del root efímero (stage-1). Solo rutas desechables que
    # no sean mountpoints:
    # - /var/lib/ephemeral-test: ruta de QA creada por tmpfiles abajo.
    # - /var/cache: datos de caché regenerables (FHS); los servicios de la VM
    #   guardan su estado en /var/lib o /var/backup, nunca aquí.
    # Se descartan /tmp y /var/tmp: la aserción del módulo las protege con
    # todo su árbol y /var/tmp debe conservarse entre reinicios (FHS). Además
    # /tmp suele ser tmpfs y el wipe rechazaría atravesar otro montaje.
    my.impermanence.wipe.enable = true;
    my.impermanence.wipe.paths = [
      "/var/lib/ephemeral-test"
      "/var/cache"
    ];

    # Estado de la malla: base de datos y claves de Headscale, más la
    # identidad del cliente Tailscale. Lo persiste el módulo de impermanencia
    # (con el dueño de cada servicio) cuando headscale/tailscale están activos:
    # declararlo aquí otra vez sería un dirPath duplicado.

    # Contraseña del repo restic de QA: se genera aleatoriamente en el arranque
    # y nunca está en claro en el repo. Vive en /var/lib/restic (persistido).
    systemd.services.restic-qa-password = {
      description = "Generar contraseña aleatoria para el repositorio restic de QA";
      wantedBy = [ "multi-user.target" ];
      before = [ "restic-backups-daily.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        UMask = "0077";
        StateDirectory = "restic";
        StateDirectoryMode = "0700";
      };
      script = ''
        if [ ! -s /var/lib/restic/qa-password ]; then
          ${pkgs.coreutils}/bin/head -c 32 /dev/urandom | ${pkgs.coreutils}/bin/base64 -w0 > /var/lib/restic/qa-password
        fi
      '';
    };

    # Contraseña del repo restic offsite de QA: aleatoria en el arranque,
    # nunca en claro en el repo. Es solo de QA; producción usará sops-nix con
    # custodia offline de la copia (ADR-0006).
    systemd.services.restic-offsite-password = {
      description = "Generar contraseña aleatoria para el repositorio restic offsite de QA";
      wantedBy = [ "multi-user.target" ];
      before = [ "restic-backups-offsite.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        UMask = "0077";
        StateDirectory = "restic";
        StateDirectoryMode = "0700";
      };
      script = ''
        if [ ! -s /var/lib/restic/offsite-password ]; then
          ${pkgs.coreutils}/bin/head -c 32 /dev/urandom | ${pkgs.coreutils}/bin/base64 -w0 > /var/lib/restic/offsite-password
        fi
      '';
    };

    # Datos de prueba del restore y ruta QA del wipe dirigido.
    systemd.tmpfiles.rules = [
      "d /var/lib/backup-test 0755 root root -"
      "f /var/lib/backup-test/known.txt 0644 root root - contenido-de-prueba-qa"
      # Ruta QA del wipe dirigido: se borra en stage-1 en cada arranque.
      "d /var/lib/ephemeral-test 0755 root root -"
    ];

    my.sops.enable = true;
    # QA del servidor Attic (#49): atticd corre en la VM con SQLite y
    # almacenamiento local. El servidor real vivirá en enerbyservice.
    # La caché "enerby" ya existe: con su clave pública conocida, el
    # módulo atticd activa el cliente (my.cache.attic).
    my.atticd.enable = true;
    my.atticd.publicKey = "enerby:SAf3eg7DvMFiJECOcLgAWoNw2MDpjYYGn9PCgL5BF6Y=";
    my.cache.attic.enable = lib.mkDefault false;

    # QA de la malla zero-trust (#29): Headscale y cliente Tailscale en el
    # propio host como nodo de prueba. El módulo escucha en loopback por
    # defecto; este host lo abre a la LAN (abajo).
    my.headscale.enable = true;

    # QA LAN (#29b): extender la malla al segmento de la VM (192.0.2.0/24 en los ejemplos).
    # Headscale escucha en todas las interfaces y se anuncia con la IP de la
    # LAN de enerbyvm; el firewall abre SOLO el puerto de control TCP 8081.
    my.headscale.address = "0.0.0.0";

    # TLS autofirmado (#29c): ACME necesita el token de Cloudflare, que está
    # bloqueado, así que Headscale sirve https con una CA local generada en la
    # activación (persistida en /var/lib/headscale/tls). Hay que confiar en esa
    # CA en cada cliente (ver runbook mesh); es una CA de QA, no pública.
    my.headscale.tls.enable = true;
    # IP de la LAN del host (placeholder en evaluación pura).
    my.headscale.serverUrl = "https://${lanAddress}:8081";

    # Política ACL de mínimo privilegio (#29e), validada con
    # `headscale policy check`. Los nodos sin tag no casan con las reglas de
    # tag y su tráfico de malla queda denegado (allow-all solo era el
    # default sin política); la conexión al plano de control no se ve
    # afectada. Ver docs/public/runbooks/mesh.md.
    my.headscale.policyFile = ../../features/headscale/policy.hujson;

    # Tailscale SSH probado en la VM (conexión por la malla desde un nodo
    # tag:client devolvió TS_SSH_OK): se habilita de forma declarativa.
    my.headscale.tailscaleSsh.enable = true;

    # Proxy TLS (#28): Caddy sirve mesh.enerby.dev con un certificado de
    # Let's Encrypt emitido por ACME DNS-01 contra Cloudflare. El reto no
    # necesita el puerto 80, pero Caddy abre 80 y 443.
    my.proxy.enable = true;

    # QA del slice de contenedores (#35): contenedor NixOS declarativo
    # (systemd-nspawn) para probar la vía de "servicios del sistema" de
    # OQ-009. Se desactiva en el test de VM para no añadir carga.
    my.containers.enable = true;
    # QA OQ-009: contenedor OCI (podman) por servicio. También se desactiva
    # en el test de VM.
    my.containers.oci.enable = true;

    networking.firewall.allowedTCPPorts = [ 8081 ];

    # QA: la VM es desechable y Colmena se conecta como `enerby`, así que ese
    # usuario necesita sudo sin contraseña para activar perfiles. NUNCA copiar
    # esta regla a una máquina de producción.
    security.sudo.extraRules = [
      {
        users = [ "enerby" ];
        commands = [
          {
            command = "ALL";
            options = [ "NOPASSWD" ];
          }
        ];
      }
    ];
  };

  flake.nixosConfigurations.enerbyvm = inputs.nixpkgs.lib.nixosSystem {
    modules = enerbyvmModules;
  };

  # Plantilla de instalación declarativa (issue #32), expuesta como output de
  # disko para `disko-install`. No se importa en la configuración del host:
  # así el arranque actual (GRUB BIOS sobre /dev/vda) no cambia. Se usa con
  #   nix run 'github:nix-community/disko/latest#disko-install' -- \
  #     --flake .#enerbyvm --disk vda /dev/vda
  # ¡Ese comando FORMATEA /dev/vda! El prefijo _ evita que import-tree cargue
  # _disko.nix como módulo flake-parts.
  flake.diskoConfigurations.enerbyvm = import ./_disko.nix;

  # Hive de Colmena para desplegar por push en la LAN (ADR-0008).
  # La VM se alcanza por SSH con clave; el nodo se construye aquí
  # (buildOnTarget = false) salvo que se pida lo contrario.
  flake.colmenaHive = inputs.colmena.lib.makeHive {
    meta.nixpkgs = import inputs.nixpkgs { system = "x86_64-linux"; };
    enerbyvm = {
      imports = enerbyvmModules;
      deployment = {
        targetHost = lanAddress; # SDN_LAN_ADDRESS o placeholder en evaluación pura
        targetUser = "enerby";
        buildOnTarget = false;
        tags = [
          "vm"
          "qa"
        ];
      };
    };
  };
}
