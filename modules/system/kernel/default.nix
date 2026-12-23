_: {
  # Política del EPIC #39 (SDN-034): kernel y módulos out-of-tree de UNA sola
  # instancia. Nix no puede comprobar en evaluación de qué kernelPackages
  # salió un paquete, y un módulo compilado contra otro kernel no carga
  # (vermagic distinto): el fallo aparece en el arranque, no al evaluar. Por
  # eso la regla se documenta aquí y en el runbook, y se revisa en el diff.
  #
  #   BIEN: boot.extraModulePackages = [ config.boot.kernelPackages.nvidia_x11 ];
  #   MAL:  boot.extraModulePackages = [ pkgs.linuxPackages_6_12.nvidia_x11 ];
  #
  # El paquete de módulo debe venir del MISMO conjunto que boot.kernelPackages
  # (config.boot.kernelPackages.<paquete>), nunca de pkgs.linuxPackages_<otra>.
  flake.nixosModules.kernel =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.my.kernel = {
        package = lib.mkOption {
          type = lib.types.raw;
          default = pkgs.linuxPackages;
          description = ''
            Conjunto de kernel del host (p. ej. pkgs.linuxPackages,
            pkgs.linuxPackages_latest o pkgs.linuxPackages_6_12). Se asigna a
            boot.kernelPackages. Los módulos out-of-tree deben salir de este
            mismo conjunto.
          '';
        };

        extraModulePackages = lib.mkOption {
          type = lib.types.listOf lib.types.package;
          default = [ ];
          description = ''
            Módulos out-of-tree que acompañan al kernel. Cada paquete debe
            venir del mismo conjunto que my.kernel.package:
            config.boot.kernelPackages.<paquete>, no
            pkgs.linuxPackages_<otra>.<paquete>.
          '';
        };
      };

      config = {
        boot.kernelPackages = config.my.kernel.package;
        boot.extraModulePackages = config.my.kernel.extraModulePackages;
      };
    };
}
