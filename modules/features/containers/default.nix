_: {
  flake.nixosModules.containers =
    {
      config,
      lib,
      ...
    }:
    {
      options.my.containers.enable = lib.mkEnableOption "contenedor de demonstración con nixos-containers";
      options.my.containers.oci.enable = lib.mkEnableOption "contenedor OCI de demostración con podman";

      config = lib.mkMerge [
        (lib.mkIf config.my.containers.enable {
          containers.demo = {
            autoStart = true;
            privateNetwork = true;
            hostAddress = "10.100.0.1";
            localAddress = "10.100.0.2";
            config = {
              system.stateVersion = "26.11";
              environment.etc."container-info".text = "Synaptic Dendritic NixOS container\n";
              systemd.services.demo-responder = {
                description = "Servicio mínimo del contenedor demo";
                wantedBy = [ "multi-user.target" ];
                serviceConfig = {
                  Type = "oneshot";
                  RemainAfterExit = true;
                  ExecStart = "/run/current-system/sw/bin/true";
                };
              };
            };
          };
        })
        (lib.mkIf config.my.containers.oci.enable {
          virtualisation.podman.enable = true;
          virtualisation.oci-containers = {
            backend = "podman";
            containers.demo-oci = {
              image = "docker.io/library/nginx:alpine";
              ports = [ "127.0.0.1:18080:80" ];
            };
          };
        })
      ];
    };
}
