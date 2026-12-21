{ ... }: {
  flake.nixosModules.network = { ... }: {
    networking.hostName = "enerbyvm";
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
}
