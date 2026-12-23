{ self, inputs, ... }: {
  # VPS de servicios: hardware de plantilla + perfil de servidor.
  # El perfil no fija identidad ni disco de arranque (ver
  # docs/public/architecture.md), así que el host los declara.
  flake.nixosConfigurations.enerbyservice = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./_hardware-configuration.nix
      self.nixosModules.server
      {
        my.networking.hostName = "enerbyservice";

        # Se fija al crear el host y no se cambia a la ligera: condiciona
        # las migraciones de estado de NixOS (ver las release notes antes
        # de tocarlo).
        system.stateVersion = "26.11";

        # VPS en la nube: el disco arranca en UEFI y no hay BIOS que
        # instalar. "nodev" es el valor por defecto de NixOS para
        # boot.loader.grub.device: evita que un despliegue accidental
        # escriba GRUB en el MBR de /dev/sda. La instalación real debe
        # generar el hardware con nixos-facter/disko y configurar EFI
        # (systemd-boot o grub con efiSupport).
        my.boot.grubDevice = "nodev";
      }
    ];
  };
}
