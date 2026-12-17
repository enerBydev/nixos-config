# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      <home-manager/nixos>
    ];

  # Use the GRUB 2 boot loader.
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/vda";
  boot.loader.grub.useOSProber = true;
  # Use provided UUIDs instead of blkid probing (required for btrfs subvolumes)
  boot.loader.grub.fsIdentifier = "provided";

  # Hibernación (suspend-to-disk): reanudar desde la partición swap.
  boot.resumeDevice = "/dev/disk/by-uuid/22222222-2222-2222-2222-222222222222";
  powerManagement.enable = true;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Servidor SSH (el módulo abre el puerto 22 en el firewall).
  services.openssh.enable = true;

  # Set your time zone.
  time.timeZone = "America/Matamoros";

  # Select internationalisation properties.
  i18n.defaultLocale = "es_MX.UTF-8";

  # Enable the COSMIC Desktop Environment (official NixOS docs, 25.05+).
  services.displayManager.cosmic-greeter.enable = true;
  services.desktopManager.cosmic.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "latam";
    variant = "nodeadkeys";
  };

  # Configure console keymap
  console.keyMap = "la-latin1";

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    # jack.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."enerby" = {
    isNormalUser = true;
    description = "enerby";
    extraGroups = [ "networkmanager" "wheel" ];
    shell = pkgs.zsh;
    packages = with pkgs; [
    #  thunderbird
    ];
  };

  # Install firefox.
  programs.firefox.enable = true;

  # Carga automática de entornos por proyecto (direnv + nix-direnv).
  programs.direnv.enable = true;
  programs.direnv.nix-direnv.enable = true;

  # Git a nivel sistema (la identidad se define en Home Manager).
  programs.git.enable = true;

  # Zsh como shell interactivo (bash queda disponible como fallback).
  programs.zsh.enable = true;

  # Inicialización de zoxide en bash.
  programs.bash.interactiveShellInit = ''
    eval "$(zoxide init bash)"
  '';

  # Fuentes con soporte de iconos y emojis.
  fonts.packages = with pkgs; [
    jetbrains-mono
    nerd-fonts.jetbrains-mono
    noto-fonts-color-emoji
  ];

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Limpieza automática del store: semanal, conservando generaciones de 30 días.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  # Habilitar Nix flakes y el nuevo CLI (nix develop, templates, etc.).
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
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

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  # Home Manager: configuración declarativa del usuario.
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.users."enerby" = {
    home.username = "enerby";
    home.homeDirectory = "/home/enerby";
    home.stateVersion = "26.11";

    # Identidad de Git del usuario.
    programs.git = {
      enable = true;
      settings = {
        user = {
          name = "enerBydev";
          email = "enerby@users.noreply.github.com";
        };
        init.defaultBranch = "main";
      };
    };

    # --- Zsh: shell interactivo ---
    programs.zsh = {
      enable = true;

      # Historial: compartido entre terminales, sin duplicados, 100k líneas.
      history = {
        size = 100000;
        save = 100000;
        share = true;
        ignoreDups = true;
        ignoreAllDups = true;
        ignoreSpace = true;
        expireDuplicatesFirst = true;
        extended = true;
      };

      historySubstringSearch.enable = true;

      setOptions = [
        "AUTOCD"
        "EXTENDED_GLOB"
        "CORRECT"
        "MENU_COMPLETE"
        "INTERACTIVE_COMMENTS"
        "NO_BEEP"
      ];

      shellAliases = {
        ll = "eza -l";
        cat = "bat";
      };

      syntaxHighlighting.enable = true;

      # Predictor de comandos (sugerencias desde historial y completions).
      autosuggestion = {
        enable = true;
        highlight = "fg=#6c6c6c";
        strategy = [ "history" "completion" ];
      };

      # Completions extra + menú de selección.
      completionInit = ''
        fpath+=("${pkgs.zsh-completions}/share/zsh/site-functions" "${pkgs.nix-zsh-completions}/share/zsh/site-functions" "${pkgs.nix-zsh-completions}/share/zsh/plugins/nix")
        zstyle ':completion:*' menu select
        zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*'
        autoload -U compinit && compinit
      '';

      # Abreviaturas inteligentes (listas para agregar las tuyas).
      zsh-abbr.enable = true;

      plugins = [
        {
          name = "you-should-use";
          src = pkgs.zsh-you-should-use;
          file = "share/zsh/plugins/you-should-use/you-should-use.plugin.zsh";
        }
        {
          name = "zsh-vi-mode";
          src = pkgs.zsh-vi-mode;
          file = "share/zsh-vi-mode/zsh-vi-mode.zsh";
        }
      ];
    };

    # Integraciones de herramientas con zsh.
    programs.starship.enable = true;
    programs.starship.enableZshIntegration = true;
    programs.zoxide.enable = true;
    programs.zoxide.enableZshIntegration = true;
    programs.fzf.enable = true;
    programs.fzf.enableZshIntegration = true;
    programs.broot.enable = true;
    programs.broot.enableZshIntegration = true;
    programs.atuin.enable = true;
    programs.atuin.enableZshIntegration = true;
    programs.atuin.settings = { auto_sync = false; };
    programs.yazi.enable = true;
    programs.yazi.enableZshIntegration = true;
    programs.carapace.enable = true;
    programs.carapace.enableZshIntegration = true;
    programs.direnv.enable = true;
    programs.direnv.nix-direnv.enable = true;
  };

  system.stateVersion = "26.11"; # Did you read the comment?

}
