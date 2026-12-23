_: {
  flake.nixosModules.containers =
    {
      config,
      lib,
      ...
    }:
    {
      options.my.containers.enable = lib.mkEnableOption "contenedor de demonstración con nixos-containers";

      config = lib.mkIf config.my.containers.enable {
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
      };
    };
}
