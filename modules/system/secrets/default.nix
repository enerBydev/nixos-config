{ inputs, ... }: {
  flake.nixosModules.sops = { config, lib, ... }: {
    imports = [ inputs.sops-nix.nixosModules.sops ];
    options.my.sops.enable = lib.mkEnableOption "sops-nix";
    config = lib.mkIf config.my.sops.enable {
      sops.age.keyFile = "/var/lib/sops-nix/age.key";
      sops.defaultSopsFile = ./secrets.yaml;
      sops.secrets.demo = { }; # modo 0400 por defecto
    };
  };
}
