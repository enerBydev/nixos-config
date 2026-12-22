{ ... }: {
  flake.nixosModules.enerbyvmSystem = { ... }: {
    # Configuración del host movida a módulos feature (modules/features/*, R3).
    system.stateVersion = "26.11";
  };
}
