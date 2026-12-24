{ inputs, ... }: {
  flake.nixosModules.sops = { config, lib, ... }: {
    imports = [ inputs.sops-nix.nixosModules.sops ];
    options.my.sops.enable = lib.mkEnableOption "sops-nix";
    config = lib.mkIf config.my.sops.enable (
      let
        # Un directorio de secretos por host, derivado de
        # my.networking.hostName: modules/system/secrets/hosts/<host>/.
        # Cada fichero está cifrado solo para ese host y el operador (ver
        # .sops.yaml): un host no puede descifrar los secretos de otro.
        hostSecretsDir = ./hosts + "/${config.my.networking.hostName}";
      in
      {
        # Sin la carpeta del host no hay secretos que descifrar: falla en
        # evaluación con un mensaje que dice qué crear, en vez de arrancar un
        # sistema con /run/secrets incompleto (p. ej. sin contraseña de enerby).
        assertions = [
          {
            assertion = builtins.pathExists (hostSecretsDir + "/secrets.yaml");
            message = ''
              my.sops.enable está activo, pero no existe
              modules/system/secrets/hosts/${config.my.networking.hostName}/secrets.yaml.
              Cada host tiene su carpeta modules/system/secrets/hosts/<host>/ con
              secrets.yaml (y, si aplica, ntfy.yaml/atticd.yaml), cifrada para la
              clave pública de ESE host y la del operador. Crea el fichero para
              my.networking.hostName = "${config.my.networking.hostName}" o corrige el hostName.
            '';
          }
        ]
        ++ lib.optional (lib.attrByPath [ "my" "monitoring" "enable" ] false config) {
          assertion = builtins.pathExists (hostSecretsDir + "/ntfy.yaml");
          message = ''
            my.monitoring.enable está activo, pero no existe
            modules/system/secrets/hosts/${config.my.networking.hostName}/ntfy.yaml.
            Créalo cifrado para la clave de ESE host y la del operador, o
            desactiva monitoring en este host.
          '';
        }
        ++ lib.optional (lib.attrByPath [ "my" "atticd" "enable" ] false config) {
          assertion = builtins.pathExists (hostSecretsDir + "/atticd.yaml");
          message = ''
            my.atticd.enable está activo, pero no existe
            modules/system/secrets/hosts/${config.my.networking.hostName}/atticd.yaml.
            Créalo cifrado para la clave de ESE host y la del operador, o
            desactiva atticd en este host.
          '';
        };

        sops.age.keyFile = "/var/lib/sops-nix/age.key";
        sops.defaultSopsFile = hostSecretsDir + "/secrets.yaml";
        sops.secrets.demo = { }; # modo 0400 por defecto
        # Contraseña del usuario enerby. neededForUsers la descifra antes de
        # crear las cuentas; con mutableUsers = false el hash manda en /etc/shadow.
        sops.secrets.user-password = {
          mode = "0400";
          neededForUsers = true;
        };
        # Secretos del stack de observabilidad. Solo se declaran si monitoring
        # está activo, porque el usuario grafana lo crea ese módulo.
        sops.secrets.grafana-admin-password =
          lib.mkIf (lib.attrByPath [ "my" "monitoring" "enable" ] false config)
            {
              mode = "0400";
              owner = "grafana";
              group = "grafana";
            };
        sops.secrets.grafana-secret-key =
          lib.mkIf (lib.attrByPath [ "my" "monitoring" "enable" ] false config)
            {
              mode = "0400";
              owner = "grafana";
              group = "grafana";
            };
        # Credenciales de ntfy. Fichero propio (ntfy.yaml, en la carpeta del
        # host) porque se creó después que secrets.yaml. systemd las lee como
        # root (EnvironmentFile de ntfy y LoadCredential del puente), por eso
        # 0400/root es suficiente.
        sops.secrets.ntfy-auth-env = lib.mkIf (lib.attrByPath [ "my" "monitoring" "enable" ] false config) {
          sopsFile = hostSecretsDir + "/ntfy.yaml";
        };
        sops.secrets.ntfy-bridge-auth = lib.mkIf (lib.attrByPath [
          "my"
          "monitoring"
          "enable"
        ] false config) { sopsFile = hostSecretsDir + "/ntfy.yaml"; };
        # Secreto HS256 del servidor Attic. Fichero propio (atticd.yaml, en la
        # carpeta del host) porque se creó después que secrets.yaml. root lo
        # consume como EnvironmentFile de atticd y de atticd-atticadm; nunca
        # entra en el store.
        sops.secrets.atticd-env = lib.mkIf (lib.attrByPath [ "my" "atticd" "enable" ] false config) {
          sopsFile = hostSecretsDir + "/atticd.yaml";
        };
        # Token de API de Cloudflare para el reto ACME DNS-01 (lego lo lee
        # como CLOUDFLARE_DNS_API_TOKEN). Solo se declara si el proxy está
        # activo: es su environmentFile.
        sops.secrets.cloudflare-dns-env = lib.mkIf (lib.attrByPath [
          "my"
          "proxy"
          "enable"
        ] false config) { };
      }
    );
  };
}
