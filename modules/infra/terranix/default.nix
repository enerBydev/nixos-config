{ inputs, ... }:
{
  imports = [ inputs.terranix.flakeModule ];

  perSystem = { pkgs, config, ... }: {
    terranix = {
      # The only configuration is named `synaptic`, and `exportApps` only
      # exports apps for a configuration named `default`: it would add nothing.
      exportApps = false;
      # `devShells.default` (modules/dev/devshell.nix) provides opentofu and
      # terranix, so the per-configuration shell generated here is redundant.
      exportDevShells = false;
      # The default package would be the apply script. Export the generated
      # JSON as `packages.synaptic` instead so it can be inspected with
      # `nix build .#packages.x86_64-linux.synaptic`; the apply script stays
      # available as `packages.synaptic-apply`.
      exportPackages = false;

      terranixConfigurations.synaptic = {
        terraformWrapper.package = pkgs.opentofu;
        modules = [ ./_synaptic.nix ];
      };
    };

    packages = {
      synaptic = config.terranix.terranixConfigurations.synaptic.result.terraformConfiguration;
      synaptic-apply = config.terranix.terranixConfigurations.synaptic.result.app;
    };
  };
}
