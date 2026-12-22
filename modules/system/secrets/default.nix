{ inputs, ... }: {
  flake.nixosModules.sops = { config, lib, ... }: {
    imports = [ inputs.sops-nix.nixosModules.sops ];
    options.my.sops.enable = lib.mkEnableOption "sops-nix";
    config = lib.mkIf config.my.sops.enable {
      sops.age.keyFile = "/var/lib/sops-nix/age.key";
      sops.defaultSopsFile = ./secrets.yaml;
      sops.secrets.demo = { }; # modo 0400 por defecto
      # Contraseña del usuario enerby. neededForUsers la descifra antes de
      # crear las cuentas; con mutableUsers = false el hash manda en /etc/shadow.
      sops.secrets.user-password = {
        mode = "0400";
        neededForUsers = true;
      };
    };
  };
}
