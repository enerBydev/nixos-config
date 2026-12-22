{ ... }: {
  flake.nixosModules.boot = { config, lib, ... }: {
    options.my.boot.grubDevice = lib.mkOption {
      type = lib.types.str;
      default = "";
      example = "/dev/vda";
      description = ''
        Dispositivo donde se instala GRUB (esquema BIOS/legacy). Si queda
        vacío no se define boot.loader.grub.device: el host debe fijarlo o
        usar EFI.
      '';
    };

    config = {
      boot.loader.grub.enable = true;
      # TODO(R2): sustituir por UUID/EFI según firmware.
      boot.loader.grub.device =
        lib.mkIf (config.my.boot.grubDevice != "") config.my.boot.grubDevice;
      boot.loader.grub.useOSProber = true;
      # Acota las entradas de GRUB para no llenar la partición de /boot.
      boot.loader.grub.configurationLimit = 10;
      boot.loader.grub.fsIdentifier = "provided"; # TODO(R2): revisar auditoría NC-10.

      powerManagement.enable = true;
      boot.resumeDevice = lib.mkIf (config.swapDevices != []) (builtins.head config.swapDevices).device;
    };
  };
}
