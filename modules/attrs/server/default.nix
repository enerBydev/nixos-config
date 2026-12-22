{ self, ... }: {
  # Perfil de servidor: agrupa lo que necesita un nodo sin escritorio.
  # Lo consume un host con self.nixosModules.server; los my.*.enable siguen
  # siendo decisión del host (aquí solo se importan capacidades).
  #
  # srvos no se usa como base: core (boot, locale, nix, user) y network
  # (SSH, firewall) ya cubren lo que aportaría su módulo de servidor, y sería
  # una entrada extra que seguir frente a nixpkgs 26.11.
  flake.nixosModules.server = { ... }: {
    imports = with self.nixosModules; [
      core
      network
      cache
      sops
      homeManager
      monitoring
      atticd
      backup
      impermanence
    ];
  };
}
