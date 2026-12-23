_: {
  flake.nixosModules.packages = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
      wget
      opencode

      # CLI base
      ripgrep
      fd
      bat
      eza
      tree
      jq
      yq-go
      unzip
      zip
      p7zip
      unrar
      file
      rsync
      openssl
      gnupg
      openssh
      lsof
      socat
      tmux
      htop
      btop
      pciutils
      usbutils

      # Git / colaboración
      gh
      git-lfs

      # Flujo de proyectos Nix (direnv/nix-direnv vienen del módulo)
      devenv

      # Aplicaciones de escritorio
      sublime4
      obsidian
      mpv
      imv
      zathura

      # Python global (scripts fuera de proyectos)
      (python3.withPackages (ps: [ ps.pip ]))

      # Base para compilar dependencias nativas
      gcc
      gnumake
      pkg-config
      cmake
    ];
  };
}
