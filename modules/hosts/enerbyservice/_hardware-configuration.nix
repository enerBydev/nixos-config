# PLANTILLA de hardware para un VPS (host enerbyservice). NO es la
# configuración real de ninguna máquina: solo permite evaluar y construir.
#
# ANTES DE INSTALAR O DESPLEGAR:
#   1. Arranca el VPS con el ISO de NixOS.
#   2. Genera el hardware real con nixos-facter (o nixos-generate-config).
#   3. Particiona con disko (UEFI + el esquema que pida el proveedor).
#   4. Sustituye este archivo por la salida real y revisa root, swap e initrd.
# Desplegarlo tal cual puede dejar el VPS sin arranque: /dev/sda1 y el
# swapfile son supuestos de la plantilla, no hechos del proveedor.
{ modulesPath, ... }:
{
  # Virtio, qemu-guest-agent y módulos de disco del perfil de invitado QEMU.
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_blk"
    "ahci"
    "sd_mod"
    "sr_mod"
  ];
  boot.kernelModules = [ ];
  boot.extraModulePackages = [ ];

  # Supuesto: disco único con una partición ext4 para root. En un VPS real
  # puede ser /dev/vda, /dev/nvme0n1p1 u otro nombre.
  fileSystems."/" = {
    device = "/dev/sda1";
    fsType = "ext4";
  };

  # Swap sin partición dedicada: se crea el archivo al activar. Ajustar el
  # tamaño a la RAM real antes de usar hibernación.
  swapDevices = [
    {
      device = "/swapfile";
      size = 4096;
    }
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
}
