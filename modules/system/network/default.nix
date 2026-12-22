{ ... }: {
  flake.nixosModules.network = { config, lib, ... }: {
    options.my.networking.hostName = lib.mkOption {
      type = lib.types.str;
      default = "nixos";
      example = "enerbyvm";
      description = ''
        Nombre del host. El perfil no impone uno: cada host lo fija.
      '';
    };

    config = {
      networking.hostName = config.my.networking.hostName;
      networking.networkmanager.enable = true;

      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "no";
        };
      };
      networking.firewall.enable = true;
    };
  };
}
