{ inputs, ... }: {
  flake.nixosModules.sops = { config, lib, ... }: {
    imports = [ inputs.sops-nix.nixosModules.sops ];
    options.my.sops.enable = lib.mkEnableOption "sops-nix";
    config = lib.mkIf config.my.sops.enable {
      sops.age.keyFile = "/var/lib/sops-nix/age.key";
      sops.defaultSopsFile = ./secrets.yaml;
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
      # Credenciales de ntfy. Fichero sops propio (ntfy.yaml) porque se creó
      # después que secrets.yaml. systemd las lee como root (EnvironmentFile de
      # ntfy y LoadCredential del puente), por eso 0400/root es suficiente.
      sops.secrets.ntfy-auth-env = lib.mkIf (lib.attrByPath [ "my" "monitoring" "enable" ] false config) {
        sopsFile = ./ntfy.yaml;
      };
      sops.secrets.ntfy-bridge-auth = lib.mkIf (lib.attrByPath [
        "my"
        "monitoring"
        "enable"
      ] false config) { sopsFile = ./ntfy.yaml; };
      # Secreto HS256 del servidor Attic. Fichero propio (atticd.yaml) porque
      # se creó después que secrets.yaml. root lo consume como EnvironmentFile
      # de atticd y de atticd-atticadm; nunca entra en el store.
      sops.secrets.atticd-env = lib.mkIf (lib.attrByPath [ "my" "atticd" "enable" ] false config) {
        sopsFile = ./atticd.yaml;
      };
      # Token de API de Cloudflare para el reto ACME DNS-01 (lego lo lee
      # como CLOUDFLARE_DNS_API_TOKEN). Solo se declara si el proxy está
      # activo: es su environmentFile.
      sops.secrets.cloudflare-dns-env = lib.mkIf (lib.attrByPath [
        "my"
        "proxy"
        "enable"
      ] false config) { };
    };
  };
}
