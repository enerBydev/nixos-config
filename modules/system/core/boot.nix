{ ... }: {
  flake.nixosModules.boot = { config, lib, ... }: {
    boot.loader.grub.enable = true;
    boot.loader.grub.device = "/dev/vda"; # TODO(R2): sustituir por UUID/EFI según firmware.
    boot.loader.grub.useOSProber = true;
    boot.loader.grub.fsIdentifier = "provided"; # TODO(R2): revisar auditoría NC-10.

    powerManagement.enable = true;
    boot.resumeDevice = lib.mkIf (config.swapDevices != []) (builtins.head config.swapDevices).device;
  };
}
