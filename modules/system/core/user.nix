_: {
  flake.nixosModules.user =
    {
      config,
      lib,
      ...
    }:
    {
      users.users.enerby = {
        isNormalUser = true;
        description = "enerby";
        extraGroups = [
          "networkmanager"
          "wheel"
        ];
        # Login shell = el paquete de zsh del sistema. En hosts con el
        # módulo wrapper-zsh es el zsh envuelto (flake.wrappers.zsh).
        shell = config.programs.zsh.package;
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKr0/LVBl8x1U9pR8RsPmzVcWaOrJhVJK+noglEyeJuR enerby@enerbyvm"
        ];
      };
      # Solo con sops activo: sin la clave age (p. ej. la VM de test) se mantiene
      # el comportamiento por defecto y root puede hacer 'su' sin contraseña.
      users.mutableUsers = lib.mkIf config.my.sops.enable false;
      users.users.enerby.hashedPasswordFile = lib.mkIf config.my.sops.enable config.sops.secrets.user-password.path;
      # NixOS es dueño de la cuenta y del shell de login. La configuración
      # interactiva de zsh vive en Home Manager (modules/home/users/enerby).
      programs.zsh.enable = true;
      # NC-04: el completionInit de Home Manager es el único dueño de
      # compinit; evita el doble compinit de /etc/zshrc.
      programs.zsh.enableGlobalCompInit = false;
    };
}
