{ self, inputs, ... }: {
  flake.nixosModules.homeManager = { ... }: {
    imports = [ inputs.home-manager.nixosModules.home-manager ];
    home-manager.useGlobalPkgs = true;
    home-manager.useUserPackages = true;
    # Home Manager gestiona xdg.userDirs (escribe ~/.config/user-dirs.dirs); si el
    # archivo ya existe en la máquina, HM aborta con "would be clobbered". Con esto
    # el archivo previo se renombra a .hm-backup en lugar de fallar.
    home-manager.backupFileExtension = "hm-backup";
    home-manager.users.enerby = {
      imports = [ self.homeModules.enerby ];
    };
  };
}
