{ moduleWithSystem, ... }:
{
  # Wrapper nativo de foot (#55): terminal de salida única.
  # - wlib.modules.default aporta el builder.
  # - wlib.wrapperModules.foot pasa la config generada (foot.ini) por --config.
  flake.wrappers.foot = { pkgs, wlib, ... }: {
    imports = [
      wlib.modules.default
      wlib.wrapperModules.foot
    ];
    # SPEC-09: el wrapper define su paquete base.
    config.package = pkgs.foot;
  };

  # Módulo NixOS del wrapper (#55): instala el paquete envuelto del flake.
  flake.nixosModules.wrapper-foot = moduleWithSystem (
    { self', ... }: {
      environment.systemPackages = [ self'.packages.foot ];
    }
  );
}
