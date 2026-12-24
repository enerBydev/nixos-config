# Spike de microVM (issue #35). Solo eval: se expone como módulo
# flake.nixosModules.microvmDemo y no se añade a ningún host ni check
# para no construir kernels en CI.
{ inputs, ... }: {
  flake.nixosModules.microvmDemo = {
    imports = [ inputs.microvm.nixosModules.microvm ];

    microvm = {
      hypervisor = "qemu";
      vcpu = 1;
      mem = 512;
      interfaces = [
        {
          type = "user";
          id = "usernet";
          mac = "02:00:00:00:00:01";
        }
      ];
    };

    networking.hostName = "microvm-demo";
    system.stateVersion = "26.11";
  };
}
