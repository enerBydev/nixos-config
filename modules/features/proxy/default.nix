_: {
  flake.nixosModules.proxy =
    {
      config,
      lib,
      ...
    }:
    {
      options.my.proxy = {
        enable = lib.mkEnableOption "proxy inverso Caddy con certificado ACME DNS-01 (Cloudflare)";

        domain = lib.mkOption {
          type = lib.types.str;
          default = "mesh.enerby.dev";
          example = "mesh.enerby.dev";
          description = ''
            Dominio público que sirve Caddy y para el que ACME emite el
            certificado. Debe tener un registro A propio en la zona.
          '';
        };

        email = lib.mkOption {
          type = lib.types.str;
          default = "hola@enerby.dev";
          description = "Email de contacto de la cuenta ACME (Let's Encrypt).";
        };
      };

      config = lib.mkIf config.my.proxy.enable {
        # DNS-01: no hace falta abrir el puerto 80 para el reto, pero sí 443
        # para servir el certificado (el 80 se deja para redirecciones).
        security.acme.acceptTerms = true;
        security.acme.defaults.email = config.my.proxy.email;
        security.acme.certs.${config.my.proxy.domain} = {
          dnsProvider = "cloudflare";
          # Fichero de entorno de lego (CLOUDFLARE_DNS_API_TOKEN) que
          # aprovisiona sops en runtime; nunca entra en el store.
          environmentFile = config.sops.secrets.cloudflare-dns-env.path;
          # Caddy corre como su propio usuario y debe leer la clave.
          group = config.services.caddy.group;
          reloadServices = [ "caddy.service" ];
        };

        services.caddy.enable = true;
        services.caddy.virtualHosts.${config.my.proxy.domain}.extraConfig = ''
          tls /var/lib/acme/${config.my.proxy.domain}/fullchain.pem /var/lib/acme/${config.my.proxy.domain}/key.pem
          respond "Synaptic Dendritic Nix: nodo de malla OK" 200
        '';

        networking.firewall.allowedTCPPorts = [
          80
          443
        ];
      };
    };
}
