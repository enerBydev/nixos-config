{ inputs, ... }:
{
  # Política de nixpkgs (ADR-0004): nixpkgs estable es la base del sistema;
  # nixpkgs-unstable solo entra por una allowlist explícita y acotada.
  #
  # pkgs.unstable.<nombre> es SOLO para hojas y devShells (CLIs, editores,
  # herramientas de usuario). NUNCA para kernel, drivers, módulos
  # out-of-tree ni nada que enlace contra el kernel o el glibc del sistema:
  # mezclar dos nixpkgs ahí rompe la coherencia ABI (ver modules/system/kernel).
  flake.nixosModules.nixpkgs =
    {
      config,
      lib,
      ...
    }:
    {
      options.my.nixpkgs.unstablePackages = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Allowlist de paquetes de nixpkgs-unstable expuestos como pkgs.unstable.<nombre>";
      };

      config = lib.mkIf (config.my.nixpkgs.unstablePackages != [ ]) {
        nixpkgs.overlays = [
          (final: _prev: {
            unstable = lib.genAttrs config.my.nixpkgs.unstablePackages (
              name:
              inputs.nixpkgs-unstable.legacyPackages.${final.stdenv.hostPlatform.system}.${name}
                or (throw "my.nixpkgs.unstablePackages: '${name}' no existe en nixpkgs-unstable")
            );
          })
        ];
      };
    };
}
