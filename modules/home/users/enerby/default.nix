_: {
  flake.homeModules.enerby = { pkgs, config, ... }: {
    home.username = "enerby";
    home.stateVersion = "26.11";

    # Nombres de directorios XDG explícitos (en inglés) para que coincidan
    # exactamente con la lista de modules/system/impermanence. Sin esto,
    # xdg-user-dirs crea los directorios en el idioma del locale (es_MX)
    # mientras impermanence persistía los nombres ingleses.
    xdg.userDirs = {
      enable = true;
      createDirectories = true;
      desktop = "${config.home.homeDirectory}/Desktop";
      documents = "${config.home.homeDirectory}/Documents";
      download = "${config.home.homeDirectory}/Downloads";
      music = "${config.home.homeDirectory}/Music";
      pictures = "${config.home.homeDirectory}/Pictures";
      videos = "${config.home.homeDirectory}/Videos";
      templates = "${config.home.homeDirectory}/Templates";
      publicShare = "${config.home.homeDirectory}/Public";
      projects = "${config.home.homeDirectory}/Projects";
    };

    # Identidad de Git del usuario.
    programs.git = {
      enable = true;
      lfs.enable = true;
      settings = {
        user = {
          name = "enerBydev";
          email = "234652815+enerBydev@users.noreply.github.com";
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

      # Búsqueda en historial: dueño único atuin (NC-15).

      setOptions = [
        "AUTOCD"
        "EXTENDED_GLOB"
        "CORRECT"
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
        strategy = [
          "history"
          "completion"
        ];
      };

      # Completions extra + menú de selección.
      # El ZDOTDIR del wrapper zsh es read-only (store): el dump de compinit
      # debe ir a $HOME o compinit no puede escribirlo y re-escanea $fpath en
      # cada shell interactivo.
      completionInit = ''
        fpath+=("${pkgs.zsh-completions}/share/zsh/site-functions" "${pkgs.nix-zsh-completions}/share/zsh/site-functions" "${pkgs.nix-zsh-completions}/share/zsh/plugins/nix")
        zstyle ':completion:*' menu select
        zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*'
        autoload -U compinit && compinit -d "$HOME/.zcompdump"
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
    # Atuin es dueño de Ctrl-R; fzf no debe registrar el mismo atajo.
    programs.fzf.historyWidget.command = "";
    programs.broot.enable = true;
    programs.broot.enableZshIntegration = true;
    programs.atuin.enable = true;
    programs.atuin.enableZshIntegration = true;
    programs.atuin.settings = {
      auto_sync = false;
    };
    programs.yazi.enable = true;
    programs.yazi.enableZshIntegration = true;
    programs.carapace.enable = true;
    programs.carapace.enableZshIntegration = true;
    programs.direnv.enable = true;
    programs.direnv.nix-direnv.enable = true;
  };
}
