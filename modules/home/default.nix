{
  self,
  inputs,
  moduleWithSystem,
  ...
}:
{
  flake.nixosModules.homeManager = moduleWithSystem (
    { self', ... }:
    { config, lib, ... }:
    {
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
      # El zsh de HM es el wrapper del sistema si existe: evita que un zsh sin
      # envolver gane en PATH. wrapper-zsh no puede fijarlo porque un NixOS sin
      # Home Manager no tiene la opción (y condicionarlo dentro del módulo
      # provoca recursión infinita).
      home-manager.users.enerby.programs.zsh.package = lib.mkIf (
        config.home-manager.users ? enerby
        && config.programs.zsh.package.outPath == self'.packages.zsh.outPath
      ) self'.packages.zsh;
    }
  );
}
