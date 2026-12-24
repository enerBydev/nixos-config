_: {
  perSystem = { pkgs, ... }: {
    devShells.default = pkgs.mkShell {
      packages = with pkgs; [
        nixd
        statix
        deadnix
        nixfmt-rfc-style
        treefmt
        sops
        age
        ssh-to-age
        opentofu
        terranix
        restic
        attic-client
        prometheus.cli
        jq
        yq-go
        curl
        openssl
        git
        gh
        nh
        nvd
        nix-diff
        nix-tree
        nix-output-monitor
        comma
        direnv
      ];
    };
  };
}
