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

  # Home Manager: configuración declarativa del usuario.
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


    system.stateVersion = "26.11";
  };
}
