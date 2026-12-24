_: {
  flake.nixosModules.nix = _: {
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    nix.settings.trusted-users = [
      "root"
      "@wheel"
    ];
    # Por defecto allowed-users es "*": cualquier usuario local puede usar
    # el daemon. Se acota a root y wheel igual que trusted-users.
    nix.settings.allowed-users = [
      "root"
      "@wheel"
    ];
    # Retención acotada del journal: sin esto el journal crece sin límite.
    # extraConfig fue eliminado en 26.11; el equivalente es settings.Journal.
    services.journald.settings.Journal.SystemMaxUse = "500M";
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    # No se combinan nix.optimise (dedupe manual/programado) con
    # nix.settings.auto-optimise-store (dedupe en cada escritura) sin medir:
    # ambos reescriben el store y el coste en I/O y tiempo de build no está
    # cuantificado en esta VM. Decidir con medición antes de activar los dos.
    # Política ADR-0004: nunca allowUnfree global.
    nixpkgs.config.allowUnfreePackages = [
      "sublimetext4"
      "obsidian"
      "unrar"
      "zsh-abbr"
    ];
  };
}
