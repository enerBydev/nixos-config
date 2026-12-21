{ ... }: {
  flake.nixosModules.enerbyvmSystem = { pkgs, ... }: {
    # Configuración específica del host enerbyvm (pendiente de mover a features en R3).
    services.displayManager.cosmic-greeter.enable = true;
    services.desktopManager.cosmic.enable = true;
    services.printing.enable = true;

    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    programs.firefox.enable = true;
    programs.bash.interactiveShellInit = ''
      eval "$(zoxide init bash)"
    '';

    fonts.packages = with pkgs; [
      jetbrains-mono
      nerd-fonts.jetbrains-mono
      noto-fonts-color-emoji
    ];

   environment.systemPackages = with pkgs; [
     vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
     wget
     opencode

     # CLI base
     ripgrep fd fzf bat eza tree jq yq-go
     unzip zip p7zip unrar file rsync
     openssl gnupg openssh lsof socat
     tmux zoxide htop btop pciutils usbutils

     # Git / colaboración
     gh git-lfs

     # Flujo de proyectos Nix (direnv/nix-direnv vienen del módulo)
     devenv

     # Aplicaciones de escritorio
     sublime4 obsidian mpv imv zathura

     # Python global (scripts fuera de proyectos)
     (python3.withPackages (ps: [ ps.pip ]))

     # Base para compilar dependencias nativas
     gcc gnumake pkg-config cmake
   ];

system.stateVersion = "26.11";
  };
}
