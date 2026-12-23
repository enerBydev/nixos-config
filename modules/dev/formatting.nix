{ inputs, ... }: {
  imports = [
    inputs.treefmt-nix.flakeModule
    inputs.git-hooks.flakeModule
  ];

  perSystem = _: {
    treefmt = {
      projectRootFile = "flake.nix";
      programs = {
        nixfmt.enable = true;
        statix.enable = true;
        deadnix.enable = true;
      };
      settings.excludes = [
        "docs/**"
        "flake.lock"
        "*.hujson"
      ];
    };

    pre-commit.settings.hooks.treefmt.enable = true;
  };
}
