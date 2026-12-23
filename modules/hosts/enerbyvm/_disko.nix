# Plantilla de particionado declarativo para enerbyvm (issue #32).
# SOLO build/eval: no se importa en la configuración del host (el arranque
# actual no depende de disko) y no debe ejecutarse sobre el disco real sin
# querer reformatearlo.
#
# Reproduce a grandes rasgos el layout verificado de la VM: /dev/vda de 50 GiB,
# tabla MBR, root btrfs hasta 42G y swap con el resto. Los UUID finales (y los
# de subvolumen) dependen de cada instalación: no son estables entre formateos.
{
  disko.devices.disk.vda = {
    type = "disk";
    device = "/dev/vda";
    content = {
      type = "table";
      format = "msdos";
      partitions = [
        {
          name = "root";
          part-type = "primary";
          bootable = true;
          start = "1M";
          end = "42G";
          content = {
            type = "btrfs";
            extraArgs = [ "-f" ];
            subvolumes = {
              "/root" = {
                mountpoint = "/";
                mountOptions = [
                  "compress=zstd"
                  "noatime"
                ];
              };
              "/home" = {
                mountpoint = "/home";
                mountOptions = [
                  "compress=zstd"
                  "noatime"
                ];
              };
              "/nix" = {
                mountpoint = "/nix";
                mountOptions = [
                  "compress=zstd"
                  "noatime"
                ];
              };
              "/persist" = {
                mountpoint = "/persist";
                mountOptions = [
                  "compress=zstd"
                  "noatime"
                ];
              };
            };
          };
        }
        {
          name = "swap";
          part-type = "primary";
          start = "42G";
          end = "100%";
          content = {
            type = "swap";
            resumeDevice = true;
          };
        }
      ];
    };
  };
}
