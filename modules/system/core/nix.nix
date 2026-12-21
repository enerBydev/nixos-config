{ ... }: {
  flake.nixosModules.nix = { ... }: {
    nix.settings.experimental-features = [ "nix-command" "flakes" ];
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    # Política ADR-0004: nunca allowUnfree global.
    nixpkgs.config.allowUnfreePackages = [ "sublimetext4" "obsidian" "unrar" "zsh-abbr" ];
  };
}
