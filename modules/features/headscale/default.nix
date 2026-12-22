{ ... }: {
  flake.nixosModules.headscale = { config, lib, ... }: {
    options.my.headscale.enable =
      lib.mkEnableOption "malla zero-trust: servidor Headscale y cliente Tailscale en el host";

    config = lib.mkIf config.my.headscale.enable {
      # Opciones verificadas contra el módulo de nixpkgs
      # (nixos/modules/services/networking/headscale.nix, nixos-26.11) y
      # config-example.yaml de headscale 0.29.8.
      services.headscale = {
        enable = true;
        # Solo loopback. El puerto 8080 lo ocupa Attic
        # (modules/features/atticd), así que Headscale usa 8081.
        address = "127.0.0.1";
        port = 8081;

        settings = {
          server_url = "http://127.0.0.1:8081";

          # En 0.29 ya no existe ip_prefixes: el módulo expone
          # prefixes.v4/v6 (defaults: 100.64.0.0/10 y fd7a:115c:a1e0::/48).
          prefixes.v4 = "100.64.0.0/10";

          # El listener de métricas por defecto es 127.0.0.1:9090, el mismo
          # que Prometheus en enerbyvm. Se mueve a 9091.
          metrics_listen_addr = "127.0.0.1:9091";
          # El default de la CLI es :50443 (todas las interfaces).
          grpc_listen_addr = "127.0.0.1:50443";

          dns = {
            magic_dns = true;
            base_domain = "enerbyvm.mesh";
            # No reescribir el DNS del host de QA. Si se quiere probar
            # MagicDNS en el cliente: tailscale up --accept-dns.
            override_local_dns = false;
          };

          # DERP embebido no aplica: headscale exige server_url https para
          # él (config-example.yaml, 0.29.8) y aquí es http. Se conserva el
          # mapa DERP público por defecto (requiere internet).
        };
      };

      # Cliente en el propio host, nodo de prueba de la malla.
      services.tailscale.enable = true;
    };
  };
}
