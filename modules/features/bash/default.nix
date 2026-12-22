{ ... }: {
  flake.nixosModules.bash = { ... }: {
    programs.bash.interactiveShellInit = ''
      eval "$(zoxide init bash)"
    '';
  };
}
