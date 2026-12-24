_: {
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
      boot.loader.grub.device = lib.mkIf (config.my.boot.grubDevice != "") config.my.boot.grubDevice;
      # Acota las entradas de GRUB para no llenar la partición de /boot.
      boot.loader.grub.configurationLimit = 10;
      # NC-10: el disco virtio de QEMU no tiene serial (no hay
      # /dev/disk/by-id para él), así que /dev/vda es la referencia fija de
      # la definición libvirt. Las entradas de GRUB usan root=fstab: el UUID
      # se resuelve en userspace, no en el loader.
      boot.loader.grub.fsIdentifier = "provided";

      boot.resumeDevice = lib.mkIf (config.swapDevices != [ ]) (builtins.head config.swapDevices).device;
    };
  };
}
